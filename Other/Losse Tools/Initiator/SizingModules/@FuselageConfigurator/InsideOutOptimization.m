function [Section] = InsideOutOptimization(obj,Inputs,FuselagePart,x0,Pinch,H)
% Optimization to obtain sectional properties, given inside dimensions.

% Warning!
% Seat height hardcoded as 30% of headroom

if Pinch<=0
    error('Pinch cant be 0 or negative.')
end
    

%% Prepare inputs

HeadRoom = obj.Controller.getSetting('HeadRoom');

Type = Inputs.Type;
Cargo = Inputs.Cargo;
Margins = Inputs.Margins;
FloorOffset = Inputs.FloorOffset;

%% Circularity of the section

if strcmpi(Type,'Conventional')
    Circularity = 1;
elseif strcmpi(Type,'Nose') || strcmpi(Type,'Tail')
    Circularity = 0.3;
else
    Circularity = Inputs.Circularity;
end


%% W,H constraints
% Make w,h points for the constraint function based on the x0 location. 
% By taking the seat dimensions of all cabins at x0, a vector of points
% can be created which has to be enveloped by the hull in the section.

w = [];
h = [];
x0 = round(x0,5);
for i = 1:length(FuselagePart.Cabins)
    Cabin = FuselagePart.Cabins{i};
    x0start = round(Cabin.Position(1),5);
    x0end = round(Cabin.Position(1)+Cabin.x(end),5);
    if x0<x0start || x0>x0end
        continue % x0 does not cross this cabin, so continue to next cabin
    end
    
    % Determining the classname which will provide dimensions
    names = fieldnames(Cabin.Classes);
    x0min = []; x0max = [];
    classname = {};
    for j = 1:length(names) % Check if x0 is within a class block
        if Cabin.Classes.(names{j}).nPax > 0
            rows = unique(Cabin.Classes.(names{j}).SeatCoordinates(:,1),'rows')+x0start;
            % List first and last seats in this cabin
            x0min = [x0min min(rows)];
            x0max = [x0max max(rows)];
            % Store which class is at start/end of cabin
            if min(rows) <= min(x0min)
                classmin = names{j};
            end
            if max(rows) >= max(x0max)
                classmax = names{j};
            end
            % x0 is in between rows of this class, so dimenions can be used
            if any(rows<x0) && any(rows>x0)
                classname = {names{j}};
                break
            end
        end
    end
    % x0 is not within any class
    if isempty(classname);
        if x0<min(x0min) % if x0 before any class, use front class
            classname = {classmin};
        elseif x0>max(x0max) % if x0 after all classes, use aft class
            classname = {classmax};
        else % if x0 is in between rows of 2 different classes...
            [~,c1] = min(abs(x0-x0max));
            [~,c2] = min(abs(x0min-x0));
            classname = {names{c1}; names{c2}}; % ...use both
        end
    end
    
    Width = interp1(Cabin.x,Cabin.w,x0-x0start,'linear','extrap')/2;
    for j = 1:length(classname)
        % Use found classname to write constraining dimensions
        Arrangement = Cabin.Classes.(classname{j}).seatingArr(1);
        SeatWidth = Cabin.Classes.(classname{j}).seatingDim(1);
%         SeatHeight{i} = Cabin.Classes.(classname{j}).seatingDim(4);
        % Hardcoded!
        SeatHeight = HeadRoom*0.3; 

        % Store width and height values
        % [outer aisle, headrest/window, seat, floor]
        w = [w, [Width-SeatWidth*Arrangement, Width-SeatWidth/2, Width, Width-SeatWidth/2]];
        h = [h, Cabin.Position(3)+FloorOffset(1)+[Cabin.CabinHeight, HeadRoom, SeatHeight, 0]]; 
    end
end
w = w-max(w)*(1-Pinch);
w(w<0)=0; % constraints which are pinched past symmetry plane are kept 0

% Add cargo dimensions
w = [w, Cargo.w];
h = [h, -Margins.Cargo/2-Cargo.h];

% Filter constraints
constraints = unique([reshape(w,[],1),reshape(h,[],1)],'rows');
[h,I] = sort(constraints(:,2));
w=constraints(I,1);
constraints = [w,h];

%% h2 definition 

% trapzoidal height
if length(FuselagePart.Cabins)<2 
    h2 = HeadRoom - Margins.Cargo/2 + FloorOffset(1);
else % h2 is defined by cabin stacking and FloorOffsets
    h2 = FuselagePart.Cabins{1}.CabinHeight + Margins.Cargo/2 + Margins.Floor/2 + diff(FloorOffset);
end

%% Run optimization

if Circularity < 0.97 % Eccentric cross-section

    % Constraints for h1 and h3
    if ~isempty(H)
        Aeq = zeros(3,3);
        beq = zeros(3,1);
        if H(1)~=0 % H(1) is from z=0 to top of airfoil shape
            Aeq(1,1) = 1;
            beq(1) = H(1)-Margins.Hull/2-h2;
        end
        if H(2)~=0 % H(2) is from z=0 to bottom of airfoil
            Aeq(3,3) = 1;
            beq(3) = -H(2)-Margins.Hull/2;
        end
    else
        Aeq = [];
        beq = [];
    end

    % For feasible lower arc: yC >= h3. that is: -yC+h3 <= 0
    A = zeros(3,3); b = zeros(3,1);
    % A(2,2) = -1; A(2,1) = 1; b(2) = -10^-4; 
    A(3,2) = -1; A(3,3) = 1; b(3) = -10^-4;

    % Initial values
    % [h1, yC, h3]
    maximum = max([max(w),max(h)-min(h),1]);
    X = ones(3,1)*maximum*3;
    X(2) = X(2)+0.1; % to prevent infeasible first estimate

    % Bounds
    lb = [max(max(h)-h2,0.001); max(abs(min(h)), 0.001); max(abs(min(h)), 0.001)];
    ub = X*1.5;
    
    % Options for the optimization % 'notify-detailed'
    options = optimset('Display','notify-detailed','Algorithm','sqp','TolCon',1e-4,'TolFun',1e-4,'TolX',1e-6);
    % algorithms: interior-point, trust-region-reflective, sqp, active-set

    % Run optimizer
    [Y,~,exitflag] = fmincon(@(X) ObjectiveE(X,h2),X,A,b,Aeq,beq,lb,ub,@(X) nonlinconE(X,constraints,h2,Circularity),options);
    
elseif Circularity >= 0.97 % Circular section
    % The eccentric nonlincon function can not handle Circularity~1. The constraint will always be violated,
    % leaving fmincon with the impression there is no feasible solution. Therefore, a separate fmincon
    % is initiated for circular sections.
    
    % Constraints h1 or h3
    if ~isempty(H)
        Aeq = zeros(2,2);
        beq = zeros(2,1);
        if H(1)~=0 % H(1) is from z=0 to top of airfoil shape
            Aeq(1,:) = [1,1];
            beq(1) = H(1)-Margins.Hull/2;
        end
        if H(2)~=0 % H(2) is from z=0 to bottom of airfoil
            Aeq(2,:) = [-1,1];
            beq(2) = -H(2)-Margins.Hull/2;
        end
    else
        Aeq = [];
        beq = [];
    end
        
    % Initial values
    % [center height, section radius]
    maximum = max(max(w),max(h)-min(h));
    X = [0; maximum];
    
    % Bounds   
    lb = [min(h);0.1];
    ub = [max(h);2*maximum];
    
    % Options for the optimization % 'notify-detailed'
    options = optimset('Display','notify-detailed','Algorithm','interior-point','TolCon',1e-4,'TolFun',1e-4,'TolX',1e-6);
    % algorithms: interior-point, trust-region-reflective, sqp, active-set
    
    % Run optimizer
    [Xout,~,exitflag] = fmincon(@(X) ObjectiveC(X),X,[],[],Aeq,beq,lb,ub,@(X) nonlinconC(X,constraints,h2),options);
    
    % Convert to section inputs [h1, yC, h3]
    center = Xout(1); radius = Xout(2);
    Y(1) = center+radius-h2;
    Y(2) = sqrt(radius^2-center^2);
    Y(3) = radius-center;
    
end

if exitflag < 1;
    obj.showMessage(['Inside-out fuselage design had error flag: ' num2str(exitflag)])
    h1 = Y(1); yC = Y(2); h3 = Y(3);
    [Section] = obj.getSection(h1,h2,h3,yC,0);
    obj.plotSection(Section,w,h)
    if exist('Xout','var')
        figure
        angles = linspace(0,pi,101);
        hold on
        plot(constraints(:,1),constraints(:,2),'o-')
        plot(sin(angles)*radius,cos(angles)*radius+center)
        hold off
        axis equal
    end
%     keyboard
end

%% Finalize output

% Calculate section properties of final result
h1 = Y(1); yC = Y(2); h3 = Y(3);
[Section] = obj.getSection(h1,h2,h3,yC,Margins.Hull/2);
Section.x0 = x0;

if obj.FCplotdebug
    obj.plotSection(Section,w,h,true);
    pause(0.5)
end

% Calculate widths at cabin floors
for i = 1:length(FuselagePart.Cabins)
    z = FuselagePart.Cabins{i}.Position(3);
    % Determine horizontally adjacent arc
    if z > h2; arc='1';
    elseif z > 0; arc='2';
    elseif z <= 0; arc='3';
    else continue;
    end
    % Load arc
    y_center = Section.(['r' arc 'ycenter']);
    z_center = Section.(['r' arc 'zcenter']);
    radius = Section.(['r' arc]);
    % Calculate floor width
    angle = asin(abs(z-z_center)/radius);
    Section.(['FW' num2str(i)]) = y_center + cos(angle)*radius; 
end


end

function Area = ObjectiveE(X,h2)
% Objective function for Eccentric section
h1 = X(1); yC = X(2); h3 = X(3);
Section = FuselageConfigurator.getSection(h1,h2,h3,yC);
Area = Section.area;
end

function Area = ObjectiveC(X)
% Objective function for Circular section
Area = pi*X(2)^2;
end

function [c,ceq] = nonlinconE(X,constraints,h2,Circularity)
% Nonlinear constraint function for Eccentric optimization. 
% Reminder: c<=0 and ceq=0 to meet constraints

h1 = X(1); yC = X(2); h3 = X(3);
Section = FuselageConfigurator.getSection(h1,h2,h3,yC);
c=[]; ceq=[];

%% Feasible upper arc: yB > h1. 
% That is: -yB+h1 <= 0
c = [c, (h1-Section.w2)/h2];

%% Circularity
% limit ratio in radii to enforce a limit in eccentricity.

ratio1 = min(Section.r1,Section.r2)/max(Section.r1,Section.r2);
c = [c, Circularity-ratio1];

% r1 and r2 are linked,so r3 is fixed because of tangency
% ratio2 = min(Section.r3,Section.r2)/max(Section.r3,Section.r2);
% c = [c, Circularity-ratio2];


%% Cabin and Cargo within arcs

w = constraints(:,1);
h = constraints(:,2);

for i = 1:length(w)
    % Determine horizontally adjacent arc
    if h(i) > h2;       arc='1';
    elseif h(i) > 0;    arc='2';
    elseif h(i) <= 0;   arc='3';
    end
    % Load arc
    y_center = Section.(['r' arc 'ycenter']);
    z_center = Section.(['r' arc 'zcenter']);
    radius = Section.(['r' arc]);
    
    % Calculate radial distance to arc center
    r = sqrt((w(i)-y_center)^2 + (h(i)-z_center)^2);
    
    % Write constraint
    c = [c, (r-radius)/h2];
end


%% Arc 2

% beta maximum  of 45 degrees (maximum width always on arc 2)
c = [c, (abs(Section.beta)-pi/4)/(pi/3)];

% a2 minimum, r2 maximum: prevent arc 2 to end with tangency pointing outward
c = [c, (2*abs(Section.beta)-Section.a2)/(pi/3)];

% a2 maximum, r2 minimum: prevent arc 2 to end unconnectable to arc 1 or 3
c = [c, (Section.a2-(pi-2*abs(Section.beta)))/(pi/3)];

% obj.plotSection(Section,w,h)

end

function [c, ceq] = nonlinconC(X,constraints,h2)
% Nonlinear constraint function for Circular optimization. 
% Reminder: c<=0 and ceq=0 to meet constraints

center = X(1); radius = X(2);
ceq=[];

%% Cabin and Cargo within arcs

w = constraints(:,1);
h = constraints(:,2);
c = zeros(size(w));

for i = 1:length(w)
    % Calculate radial distance to center
    r = sqrt(w(i)^2 + (h(i)-center)^2);
    
    % Write constraint
    c(i) = (r-radius)/h2;
end


end

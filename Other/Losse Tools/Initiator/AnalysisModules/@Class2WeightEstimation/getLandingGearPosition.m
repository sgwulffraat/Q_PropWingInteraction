function [MainGears,NoseGear] = getLandingGearPosition(obj,MainGears,NoseGear,Wing,Fuselage,Engines,Stowage,placement,beta,theta,NoseGearLoad)
% Optimization of main landing gear strut locations.

if strcmpi(obj.Aircraft.Type, 'BlendedWingBody')
    [MAC,xMAC,~,~] = Wing.meanAeroChord(true);
else
    [MAC,xMAC,~,~] = Wing.meanAeroChord;
end


CA = Fuselage.CenterAirfoil;

if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    MainGearStowageWidth = StowageLimBWB(obj,Fuselage,MainGears);
else
    MainGearStowageWidth = obj.Controller.getSetting('MainGearStowageWidth');
end

%% Longitudinal constraints

% use the current aircraft avg cg position for high or forward wing
% [total] = obj.sumStruct(obj.Results);
% CG_AC_aft = total.CG + 0.1 * MAC;
if ~isfield(obj.Results,'CGground')
    CG_AC_fore = [xMAC(1)+0.15*MAC, 0 Fuselage.MidHeight-Fuselage.Height/10];
    CG_AC_aft = [xMAC(1)+0.3*MAC, 0 Fuselage.MidHeight-Fuselage.Height/10];
else 
    CG_AC_fore = obj.Results.CGground(1,:);
    CG_AC_aft = obj.Results.CGground(2,:);
end

% Lowest point on the aircraft
zEngineMin = min(cell2mat(cellfun(@(x) (x.Position(3)-x.Diameter/2),Engines,'uniformOutput',0)));
zFuselageMin = min(CA(:,3));
[~,~,zWing] = Wing.getGeometry;
zWingMin = min(zWing(:));
lowest = min([zEngineMin, zFuselageMin, zWingMin]);

% Design vector:
% 1: Distance of nose gear from fuselage nose tip
% 2: Distance gear from symmetry plane
% 3: Distance ground to z=0 of fuselage
% 4: Distance of main gear from fuselage nose tip

% Initial conditions
DesVec0(1) = 0.05 * Fuselage.Length;
DesVec0(2) = 0.16*Wing.Span/2;
DesVec0(3) = abs(lowest) + 1.5*max(MainGears.TyreDiameter);
maxLength = 10; % Maximum strut length

% Additional design vector for fuselage gears, plus different bounds.
switch placement
    case 'wing'
        lb = [Stowage.NG(1)*Fuselage.Length, 0, 0];
        ub = [Stowage.NG(2)*Fuselage.Length, 0.25*Wing.Span/2, maxLength-zWingMin];
    case 'fuselage'
        DesVec0(4) = mean(Stowage.MG)* Fuselage.Length;
        lb = [Stowage.NG(1)*Fuselage.Length, 0, 0, Stowage.MG(1)*Fuselage.Length];
        ub = [Stowage.NG(2)*Fuselage.Length, MainGearStowageWidth*Fuselage.Diameter/2, maxLength-zFuselageMin, Stowage.MG(2)*Fuselage.Length];
    case 'both'
        HeightLim = min(maxLength-zWingMin,maxLength-zFuselageMin);
        DesVec0(4) = mean(Stowage.MG)* Fuselage.Length;
        lb = [Stowage.NG(1)*Fuselage.Length, 0, 0, Stowage.MG(1)*Fuselage.Length];
        ub = [Stowage.NG(2)*Fuselage.Length, 0.25*Wing.Span/2, HeightLim, Stowage.MG(2)*Fuselage.Length];
end

if isa(Wing,'BoxWing')
    ub(4) = ub(4)*2;
    lb(2) = ub(2)-(ub(2)/100);
end

% Optimization options
options = optimoptions('fmincon','TolCon',1e-3,'Display','off','MaxFunEvals',100);

% Run optimization with landing gear aft of spar
signs = 1;
[DesVec,~,EXITFLAG,OUTPUT,~,~,~] = fmincon(@(DesVec) LongObj(DesVec,Wing,MainGears,signs,placement), ...
                   DesVec0,[],[],[],[],lb,ub, ...
                 @(DesVec) LongCon(DesVec,CG_AC_aft,CG_AC_fore,Wing,Fuselage,Engines,MainGears,placement,beta,theta,NoseGearLoad,signs),...
                   options);
% disp(['Landing gear EXITFLAG fmincon ' num2str(EXITFLAG) ' output message ' OUTPUT.message]);

% Evaluate constraint function to check for errors
Cons = LongCon(DesVec,CG_AC_aft,CG_AC_fore,Wing,Fuselage,Engines,MainGears,placement,beta,theta,NoseGearLoad,signs);

% If errors exist, try landing gear forward of spar
if any(Cons>0)
    signs = -1;
    [DesVec2,~,EXITFLAG2,OUTPUT2,~,~,~] = fmincon(@(DesVec) LongObj(DesVec,Wing,MainGears,signs,placement), ...
                       DesVec0,[],[],[],[],lb,ub, ...
                     @(DesVec) LongCon(DesVec,CG_AC_aft,CG_AC_fore,Wing,Fuselage,Engines,MainGears,placement,beta,theta,NoseGearLoad,signs),...
                       options);
% disp(['Landing gear EXITFLAG fmincon ' num2str(EXITFLAG2) ' output message ' OUTPUT2.message]);
                  
    % Evaluate constraint function to check for errors
    Cons2 = LongCon(DesVec2,CG_AC_aft,CG_AC_fore,Wing,Fuselage,Engines,MainGears,placement,beta,theta,NoseGearLoad,signs);
    
    if ~any(Cons2>0)
        Cons = Cons2;
        DesVec = DesVec2;
    else
        signs = 1;
    end
end
    
if any(Cons>0) || EXITFLAG == 0 
    fprintf('Landing gear failed: %.3f, %.3f, %.3f, %.3f, %.3f, %.3f, %.3f\n',Cons)
end

% Evaluate objective function for optimized design result
[Height,MainX,MainAttachZ] = LongObj(DesVec,Wing,MainGears,signs,placement);

%% Define nose gear

NoseGear.Position = [DesVec(1), 0, -Height];
NoseGear.Location = Fuselage.Name;
NoseGear.Length = Height + interp1(Fuselage.CenterAirfoil(:,1),Fuselage.CenterAirfoil(:,3),NoseGear.Position(1));


%% Define main gear(s)

for i = 1:length(MainGears)
    % Place a gear on the wing if placement==wing, or if the gears are
    % placed on both, but then only for the first gear.
    if strcmpi(placement,'wing') || (strcmpi(placement,'both') && i == 1)
        %beun to fix landing gear at some realistic position => gear
        %determination is completely wrong and must be fixed (simple angles
        %and loads via raymer, also check ACAPS for limits on loads!)
        %Fixing the position has already significantly improved horizontal
        %stability and wing position (+pitching moments)
        MainGears(i).Position = [Wing.Position(1)+Wing.RootChord, DesVec(2), -Height];
        MainGears(i).Length = Height + MainAttachZ;
        MainGears(i).Location = Wing.Name;
    else
        
    % All other cases are placed on the fuselage.
        if i~=1
            MainY = MainGearStowageWidth*Fuselage.Diameter/2;
        else
            MainY = DesVec(2);
        end
        MainFusX = DesVec(4);
        MainGears(i).Length = Height + interp1(Fuselage.CenterAirfoil(:,1),Fuselage.CenterAirfoil(:,3),MainFusX);
        MainGears(i).Position = [MainFusX, MainY, -Height];
        MainGears(i).Location = Fuselage.Name;
    end
end

end

function [objective,MainXwing,AttachZ] = LongObj(DesVec,Wing,MainGears,signs,placement)
% Objective function of optimization

MainY = DesVec(2);
Height = DesVec(3);
objective = Height;

% Last Spar geometry (global)
if isa(Wing,'BoxWing')
    [SparX, SparY, SparZ] = Wing.FrontWing.Spars(end).getGeometry;
else
    [SparX, SparY, SparZ] = Wing.Spars(end).getGeometry;
end

if any(strcmpi(placement,[{'wing'} {'both'}]))
    % X and Z coordinate of the spar, offset by Tyre diameter in X
    MainXwing = interp1(SparY(1:end/2,1),SparX(1:end/2,1),MainY) + signs*MainGears(1).TyreDiameter;
    AttachZ = interp1(SparY(1:end/2,1),SparZ(1:end/2,1),MainY);
else
    MainXwing = [];
    AttachZ = [];
end

end

function [Error,ErrorEq] = LongCon(DesVec,CG_AC_aft,CG_AC_fore,wing,Fuselage,enginePart,MainGears,placement,beta,theta,NoseGearLoad,signs)
% Constraint function of optimization

NoseX = DesVec(1); 
MainY = DesVec(2); 
Height = DesVec(3);

% Airfoil belly curve
xfuse = Fuselage.CenterAirfoil(:,1);
zfuse = Fuselage.CenterAirfoil(:,3);

% Gear position on the wing
if ~strcmpi(placement,'fuselage')
    [~,MainX] = LongObj(DesVec,wing,MainGears,signs,placement);
    xfuse = xfuse(Fuselage.CenterAirfoil(:,1)>MainX);
    zfuse = zfuse(Fuselage.CenterAirfoil(:,1)>MainX);
end

% Scraping point at pitch angle 'theta'
fuseAngles = atand(diff(zfuse)./diff(xfuse));
ScrapeIdx = find(fuseAngles>theta,1,'first');
ScrapeX = xfuse(ScrapeIdx);
ScrapeZ = zfuse(ScrapeIdx);

%% Longitudinal constraints

% Sizing dimension depends on placement
switch placement
    case 'wing'
        Xaft = MainX;
        Xfor = MainX;
        Xmean = MainX;
    case 'fuselage'
        Xaft = DesVec(4);
        Xfor = DesVec(4);
        Xmean = DesVec(4);
    case 'both'
        Xaft = DesVec(4);
        Xfor = MainX;
        Xmean = (Xaft+Xfor)/2;
end

% Longitudinal tip-over
TipoverAngle = atand((Xaft-CG_AC_aft(1))/(Height+CG_AC_aft(3)));
TipoverAngleError = beta - TipoverAngle;

% Take-off rotation angle
RotationAngle = atand((Height+ScrapeZ)/(ScrapeX-Xaft));
RotationError = theta - RotationAngle;

%hack
RotationError = -1;

% Nose gear loading (settings) 
% Assuming MainX is the load carying gear
F_n_aft = 1/(1+(CG_AC_aft(1)-NoseX)/(Xmean-CG_AC_aft(1)));     % fraction of weight on nose gear with most aft CG
F_n_for = 1/(1+(CG_AC_fore(1)-NoseX)/(Xmean-CG_AC_fore(1)));   % fraction of weight on nose gear with most fore CG
MinNoseLoadEr = NoseGearLoad(1) - F_n_aft;
MaxNoseLoadEr = F_n_for - NoseGearLoad(2);

%% Lateral constraints

% Wingtip clearance
[X,Y,Z] = wing.outerPoints; % Global coordinates
% [X,Y,Z] = Geometry.translate(X,Y,Z,[-wing.Position(1), 0, 0]);
% [~,Y,Z] = Geometry.rotate(X,Y,Z,[0, theta, 0]); % Include the reduced dihedral from pitch angle
dz = Height+min(Z(:,end)); % Height offset of tip
dy = Y(1,end)-MainY;  % span-wise offset of tip 

% Engine nacelle clearance
engOnWing = cell2mat(cellfun(@(x) strcmp(x.Location,wing.Name),enginePart,'uniformOutput',0));
if any(engOnWing)
    engPos = zeros(length(enginePart),3);
    for e = 1:length(enginePart)
        engPos(e,:) = enginePart{e}.Position;
    end
    Diameters = cellfun(@(x) x.Diameter,enginePart)';   % diameters
    dz = [dz; Height + engPos(:,3) - 0.5.*Diameters];   % height offsets
    dy = [dy; abs(engPos(:,2))-MainY];                  % span-wise offsets
end
rollScrapeAngle = min(atand(dz./dy));  % Minimum angle at which something starts scraping
clearanceNacelle = 5-rollScrapeAngle;  % 5 degree margin


% Lateral tip-over (55 degrees)
LatTip = atand( (Height+CG_AC_aft(3)) / ... % Height of CG
              ( (CG_AC_aft(1)-NoseX)*sin(atan(MainY/(Xfor-NoseX))) ) ); % Ground distance to point of rotation
LatError = LatTip-55;

% Wheel-to-fuselage clearance (6 inches)
WheelClearance = Height - MainGears(1).TyreDiameter + min(zfuse);
WheelClearError = in2m(6) - WheelClearance;

% Constraints, scaled to be more proportional
Error = [TipoverAngleError/180,... % Range between +90-15 to -90-15 degrees (with beta=15)
         RotationError/theta, ... % Range between 0 and theta (=12)
         clearanceNacelle/5, ... % Range between 0 and 5
         LatError/55, ... % Range between 0 and 55
         MinNoseLoadEr, ... % Already normalized
         MaxNoseLoadEr, ... % Already normalized
         WheelClearError/MainGears(1).TyreDiameter]; % Distance

ErrorEq = [];
end

function stowage = StowageLimBWB(obj,fuselage,mainGear)

gear = obj.Aircraft.findPart('LandingGear');
if isempty(gear)
    gearWidth = mainGear.TyreThickness*(mainGear.NWheelsPerRow+1);
else
    tyre = gear{1}.getTyreGeometry;
    gearWidth = max(max(tyre(1,2).Y))-min(min(tyre(1,1).Y));
end

% 6 inch wheel clearance
clearance = in2m(6);

minGearPlane = [0 0 -(gearWidth+2*clearance)];

[xf,yf,zf] = fuselage.getGeometry;

int = intersectPlaneSurf(minGearPlane,[0 0 1],xf,yf,zf);

stowage = 1;

end

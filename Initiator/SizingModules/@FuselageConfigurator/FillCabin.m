function [ Cab, CLnew, FeasibleCabin] = FillCabin( obj, Cab, CabinInput, Lpf, Lpr, NPA, TPA, Ltot )
% Fill cabin planform with seats, galleys, lavatories and exit doors.
% Originally created by Martijn Roelofs (2016)
% Method revised by JYB (2016)

% 1. Get planform of cabin
% 2. Get GL areas in total
% 3. Get number of exits by pax requirements
% 4. Subdivide GL areas by number of exits (equal size)
% 5. Integrate rows of seats front to back, best class first.
% 6. Place a GL block and an exit at equispaced intervals.
% 7. Stop integrating whenever a component does not fit in planform.
% 8. Check if another exit is required. If so, loop back to step 3.
% 9. With feasible design, suggest final length as new cabin length.

% TODO: Stairs between cabins, aisle-merging in taper

A_lav = CabinInput.AreaLav;
W_aisle = CabinInput.AisleWidth;
ClassFraction = Cab.ClassDistribution;
paxPerClass = round(ClassFraction*Cab.NumPax);

Ltot = Ltot + 10^-7; % Small margin for rounding errors
FeasibleCabin = false;

if any(W_aisle < 0.38)
    warning('Aisle width can not be smaller than 38 cm, due to regulations! Changing to 38 cm')
    [ind] = find(W_aisle < 0.38);
    W_aisle(ind) = 0.38;
end

% Get the Cabin object
Cab.PlotGL = {};
Cab.PlotExit = {};   
cls = fieldnames(Cab.Classes);

% Exits which will not be next to a GL block or interupt the seating.
% (Over-the-wing exits of small size)
NoGLexits = {'III','IV'};

if isempty(cls)
    error('No classes specified!')
end

%% Extract classes from input file
Wmax = zeros(size(cls));
for i=1:length(cls)
    [Cab, Wmax(i)] = ReadInClass(CabinInput, Cab, cls{i}, paxPerClass);
end

% Determine galley & lavatory area
A_gal_total = sum(structfun(@(x) x.Galley.Area    ,Cab.Classes));
A_lav_total = sum(structfun(@(x) x.Lavatory.N_lav ,Cab.Classes)) * A_lav;

%% Get amount and type of emergency exits as cell array
%MH calculate a high density passenger number for the estimation of nr. and
%type of emergency exits
%TODO: check the assignment of types, there seem to be too many type 3's
%    : BWB high density doesnt work since the rows are heavily tapered and 
%       working with the input seat arrangement (recatangular seat block) leads to large overestimation
%       FIX = wait untill first run of fillCabin complete and use traprezoidal floor that is prev. sized
if ~strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    HighDensPax = obj.getHighDensPax(Cab);
else
    HighDensPax = Cab.NumPax;
end
[EmergencyExits, Type3, SpacingRegulation] = obj.getEmergencyExits(Cab,HighDensPax);

% Compute number of GL blocks. Always one at front and back, but not at 
% the small types of exits (modify NoGLexits)
n_GL = max(sum(cellfun(@(x) ~ismember(x.Type,NoGLexits),EmergencyExits)),2);
n_exit = length(EmergencyExits);

%% Cabin planform
CabinWMax = max(Wmax); 

gamma_aft = deg2rad(TPA);
gamma_front = deg2rad(NPA);

if ~isnan(gamma_aft) && gamma_aft > 0 && Lpr < Ltot
    % there is aft taper
    L_taper_aft = Ltot-Lpr;
    W_end_taper = CabinWMax - 2*tan(gamma_aft)*L_taper_aft;
    Cab.x = [Lpr Ltot];
    Cab.w = [CabinWMax W_end_taper];
else
    W_end_taper = CabinWMax;
    Cab.x = Ltot;
    Cab.w = W_end_taper;
end
if ~isnan(gamma_front) && gamma_front > 0 && Lpf > 0
    % there is front taper
    L_taper_fr = Lpf;
    W_fr_taper = CabinWMax - 2*tan(gamma_front)*L_taper_fr;
    Cab.x = [0 Lpf Cab.x];
    Cab.w = [W_fr_taper CabinWMax Cab.w];
else
    Cab.x = [0 Cab.x];
    Cab.w = [CabinWMax Cab.w];
end

% Interpolant to determine width at some x position
WidthAtX = griddedInterpolant(Cab.x, Cab.w);

% Cumulative area
A_cum = cumtrapz(Cab.x,Cab.w);

% Subdivide GL areas based on number of exits
A_GL = (A_gal_total+A_lav_total)/n_GL;

xGL_front = getXfromArea(Cab,0,A_GL,0);
xGL_aft = getXfromArea(Cab,0,A_GL,1);

while true % Loop to add a Type 3 exit if the exits are placed too far apart

    Cab.Exits = EmergencyExits;
    dExits = (xGL_aft-xGL_front)/(n_exit-1);
    
    % x-station where the first GL block shall be placed
    xNextGL = 0;
    
    %% Place rows of seats
    x = 0;                      % current x-station
    j = 1;                      % counter for exits placement
    k = 1;                      % counter for GL placement
    placeExit = false;          % Flag to place an exit
    GL = zeros(n_GL,2);         % list of start-end x-coordinates for GL blocks
    Exits = zeros(n_exit,2);    % List of start-end x-coordinates of exits
    
    ClassOrder = {'FC','BC','ECP','EC'};
    for i=1:4;
        % Skip class if not present in inputs
        if ~isfield(Cab.Classes,ClassOrder{i})
            continue
        end
        class = Cab.Classes.(ClassOrder{i});
        class.SeatCoordinates = [];
        n_aisles = length(class.seatingArr)-1;
        w_aisles = n_aisles*class.Aisle;

        % Pax to be placed in this class
        remPax = class.nPax;

        while remPax>0 % Keep marching until entire class is placed

            if x>=xNextGL % Place GL
                % Some exits do not trigger a GL block placement.
                if x>0 && ismember(EmergencyExits{j}.Type,NoGLexits) && n_exit~=1
                    placeExit = true;
                    xNextGL = x+dExits;
                    continue
                end
                A = interp1(Cab.x,A_cum,x); % Area in cabin covered so far
                xGLend = getXfromArea(Cab,A,A_GL,0,w_aisles);
                if xGLend > Ltot % Stop FillCabin, since GL will not fit
                    CLnew = xGLend+0.1;
                    return
                end
                dx = xGLend-x; % Length of a GL block if placed at x
                GL(k,:) = [x,x+dx];
                placeExit = true;
                xNextGL = x+dExits;
                k = k+1;
                
            elseif placeExit % Place exit
                dx = EmergencyExits{j}.Width;
                if x+dx > Ltot % Stop FillCabin, since exit door will not fit
                    CLnew = x+dx;
                    return
                end
                Exits(j,:) = [x,x+dx];
                placeExit = false;
                % Some exits do not interupt the seating layout.
                if n_exit>1 && ismember(EmergencyExits{j}.Type,NoGLexits)
                    dx = 0;
                end
                j = j+1;
                
            elseif remPax>0 % Place row of seats
                dx = class.seatingDim(3);
                if x+dx > Ltot % Stop FillCabin, since seats will not fit
                    CLnew = x+dx * ...
                        ceil(remPax/sum(class.seatingArr)); % Guess for number of rows still needed
                    return
                end
                x_seat = x + dx/2;
                y_seat = PlaceRowInTaper(class, WidthAtX, x);
                n_seat = length(y_seat);
                class.SeatCoordinates = [class.SeatCoordinates; ...
                           repmat(x_seat,n_seat,1) y_seat zeros(n_seat,1)];
                remPax = remPax-n_seat;
            end
            x = x+dx;
        end

        % Write class result to the cabin object
        class.nPax = size(class.SeatCoordinates,1);
        Cab.Classes.(ClassOrder{i}) = class;
    end
    Cab.NumPax = sum( structfun(@(x) x.nPax,Cab.Classes) );

    %% With all seats placed, add final exit+GL, but exit first
    
    if j==n_exit
        dx = EmergencyExits{j}.Width;
        if x+dx > Ltot
            CLnew = x+dx;
            return
        else
            Exits(j,:) = [x,x+dx];
            x = x+dx;
        end
    end
    
    if k==n_GL 
        A = interp1(Cab.x,A_cum,x);
        xGLend = getXfromArea(Cab,A,A_GL,0,w_aisles);
        if xGLend > Ltot
            CLnew = xGLend+0.1;
            return
        else
            dx = xGLend-x;
            GL(k,:) = [x,x+dx];
            x = x+dx;
        end
    end
    
    % Suggest new cabin length to be the counter x
    CLnew = x;
    
    %% Check if exit spacing is allowed
    
    if size(Exits,1)>1 && any(diff(Exits(:,1))>SpacingRegulation)
        % Add type 3 exit in the middle of all exits
        mid_index = floor(n_exit/2);
        EmergencyExits = {EmergencyExits{1:mid_index} Type3 EmergencyExits{mid_index+1:end}};
        n_exit = n_exit+1;
    else
        % Spacing is fine, stop the while loop
        break
    end
    
end % End of while loop


for i=1:n_exit
    % Store plotdata of Exits
    w_start = WidthAtX(Exits(i,1));
    w_end = WidthAtX(Exits(i,2));
    Cab.PlotExit{end+1} = {Exits(i,:), [-w_start/2 -w_end/2]};
    Cab.PlotExit{end+1} = {Exits(i,:), [w_start/2 w_end/2]};
end

for i=1:n_GL
    % Store plotdata of GLs
    w_start = WidthAtX(GL(i,1));
    w_end = WidthAtX(GL(i,2));
    xlg = [GL(i,:) flip(GL(i,:))];
    ylg = [-w_start/2 -w_end/2 w_end/2 w_start/2];
    Cab.PlotGL{end+1} = {xlg, ylg};
end

% fprintf(' Cabin length = %.3fm\n',CLnew)
FeasibleCabin = true;
end

function x = getXfromArea(Cab,areaNormal,areaAdd,inversed,widthDeficit)
% Given a cabin surface area measured from front-to-back, this function 
%   gives the x coordinate of the point where this area is reached.
% The input 'inversed' means the area is measured back-to-front.
% The input 'widthDeficit' is used to subtract some width from the
%   calculation in the added area, because of the aisles.

    area = areaNormal+areaAdd;
    if nargin == 4
        widthDeficit = 0;
    end

    if ~inversed
        % Integral of cabin width
        A = cumtrapz(Cab.x,Cab.w);
        % X where we areaStart is reached and its width
        xStart = interp1(A,Cab.x,areaNormal);
        w = interp1(Cab.x,Cab.w,xStart);
        % Cabin outline at x beyond xStart
        p = Cab.x>=xStart;
        % Integral of cabin width, but with a widthDeficit after xStart
        A2 = cumtrapz([Cab.x(~p) xStart xStart Cab.x(p)], ...
                      [Cab.w(~p) w [w Cab.w(p)]-widthDeficit]);
        % Cabin outline x points, including xStart
        [x2,list] = unique([Cab.x(~p), xStart, xStart, Cab.x(p)],'stable');
        A2 = A2(list);
        % X where 'area' is reached
        x = interp1(A2,x2,area,'linear','extrap');
    else
        % Inversed integral
        A = cumtrapz(flip(Cab.x(end)-Cab.x),flip(Cab.w));
        % X where areaStart is reached, measured from the rear
        xStart = interp1(A,flip(Cab.x),areaNormal);
        w = interp1(Cab.x,Cab.w,xStart);
        % Cabin outline at x in front of xStart
        p = Cab.x<=xStart;
        % Integral of cabin width, but with a widthDeficit before xStart
        A2 = cumtrapz(flip(Cab.x(end)-[Cab.x(~p) xStart xStart Cab.x(p)]), ...
                      flip([Cab.w(~p) w [w Cab.w(p)]-widthDeficit]));
        % Cabin outline x points, including start
        [x2,list] = unique(flip([Cab.x(~p), xStart, xStart, Cab.x(p)]),'stable');
        A2 = A2(list);
        % X where 'area' is reached
        x = interp1(A2,x2,area,'linear','extrap');
    end
end

function [y_coords] = PlaceRowInTaper(class, WidthAtX, curr_x_start_row)

    Arrangement = class.seatingArr;
    n_aisle = length(Arrangement)-1;
    n_outer = Arrangement(1) + Arrangement(end);
    
    % get minimum cabin width
    x_start_seat = curr_x_start_row + class.seatingDim(3)/4;
    w_start_seat = WidthAtX(x_start_seat);
    w_end_seat = WidthAtX(x_start_seat + class.seatingDim(3)/2);
    w_min = min(w_start_seat,w_end_seat);
    
    % Max possible available seats
    n_max = floor( ( w_min - (n_aisle * class.Aisle) - ...
                             class.seatingDim(2)*(n_aisle+1)) / ...
                             (class.seatingDim(2) + class.seatingDim(1)));
    
    if n_max-n_outer > 0
        % Seats in between the outer aisles are possible
        while sum(Arrangement(2:end-1)) > n_max-n_outer
            % Subtract a seat from widest arrangement remaining
            [widest, I] = max(Arrangement(2:end-1));
            Arrangement(I+1) = widest-1;
        end
    elseif n_max-n_outer < 0
        % Only some seats outside the aisles can be placed
        while sum(Arrangement) > n_max
            % Subtract a seat from widest arrangement remaining
            [widest, I] = max(Arrangement);
            Arrangement(I(1)) = widest-1;
        end
    end
    w_seat = class.seatingDim(2) + class.seatingDim(1);
    w_arm = class.seatingDim(2);
    w_aisle = class.Aisle;
    
    hW = w_min / 2;
    y1 = -hW + class.seatingDim(2) + class.seatingDim(1)/2;

    [y_coords] = PlaceSeatsInRow(Arrangement, y1, w_aisle, w_seat, w_arm);
    
    % Total cumulative width of the arrangement
    W = sum(Arrangement)*w_seat + (n_aisle+1)*w_arm + w_aisle*n_aisle;
    
    % Allign arrangement with centerline of the aircraft
    shift = (hW*2-W)/2;
    y_coords = y_coords + shift;

end

function [y_coords] = PlaceSeatsInRow(seatingArr, y1, w_aisle, w_seat, w_arm)
    % Place seats along the y coordinate for arrangement 'seatingArr'.
    
    y_coords = zeros(sum(seatingArr),1);
    y_coords(1) = y1;
    seat_i = 1;
    for k = 1:numel(seatingArr)
       nseats = seatingArr(k);
       for n = 1:nseats
           if seat_i ~= 1
               if n == 1
                   y_coords(seat_i) = y_coords(seat_i-1) + w_aisle + w_seat + w_arm;
               else
                   y_coords(seat_i) = y_coords(seat_i-1) + w_seat;
               end
           end
           seat_i = seat_i + 1;
       end
    end
end

function [cab, Wmax] = ReadInClass(CabinInput, cab, className, paxPerClass)
    A_gall_pPax = CabinInput.AreaGPP;
    Pax_pLav = CabinInput.PaxpLav;
    W_aisle = CabinInput.AisleWidth;
    n_aisle = max( structfun(@(x) length(x.seatingArr)-1 ,cab.Classes));

    if strcmp(className, 'EC')
        n = 4;
    elseif strcmp(className, 'ECP')
        n = 3;
    elseif strcmp(className, 'BC')
        n = 2;
    elseif strcmp(className, 'FC')
        n = 1;
    else
        error('Non-existent class name specified!')
    end
    cab.Classes.(className).Aisle = W_aisle(n);    

    Wmax = sum(cab.Classes.(className).seatingArr)*(cab.Classes.(className).seatingDim(1) + ...
        cab.Classes.(className).seatingDim(2)) + (n_aisle+1)*cab.Classes.(className).seatingDim(2) + ...
        cab.Classes.(className).Aisle*n_aisle;
    cab.Classes.(className).A_gall_pPax = A_gall_pPax(n);
    cab.Classes.(className).Pax_pLav = Pax_pLav(n);
    cab.Classes.(className).Galley.Area = A_gall_pPax(n)*paxPerClass(n);
    cab.Classes.(className).Lavatory.N_lav = ceil(Pax_pLav(n)*paxPerClass(n));
    cab.Classes.(className).nPax = paxPerClass(n);
end
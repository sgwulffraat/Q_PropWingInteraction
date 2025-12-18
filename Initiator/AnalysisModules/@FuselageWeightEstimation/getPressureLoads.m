function obj = getPressureLoads( obj )
%GETPRESSURELOADS Calculate the loads acting on the skin in hoop- and
%longitudinal-direction and the loads acting on the trapezoid in
%hoop-direction if this is present
%   Detailed explanation goes here

FuselagePart = obj.Aircraft.findPart('Fuselage');
Sections = obj.Sections;
hasTrapezoid = ~strcmp(FuselagePart.Type,'Conventional');

%% Pressure loads
% Pressure load is assumed to act as a cylinder

r1 = obj.AvgValues(Sections.r1);
r2 = obj.AvgValues(Sections.r2);
r3 = obj.AvgValues(Sections.r3);

UnitPressure.Lineload.LongDirection.Arc1 = r1/2;
UnitPressure.Lineload.LongDirection.Arc2 = r2/2;
UnitPressure.Lineload.LongDirection.Arc3 = r3/2;

UnitPressure.Lineload.HoopDirection.Arc1 = r1;
UnitPressure.Lineload.HoopDirection.Arc2 = r2;
UnitPressure.Lineload.HoopDirection.Arc3 = r3;

%% Forces acting on the wingbox due to pressurization
% Calculate the forces acting on the trapezoid structure due to
% pressurization

UnitPressure   = TrapezoidForces(obj, Sections,UnitPressure,hasTrapezoid);

%% Write to object
obj.Loads.Pressurization.UnitPressure = UnitPressure;

end

function [s] = TrapezoidForces(obj, Sections,s,hasTrapezoid)
% the trapezoid forces are calculated from the static force equilibrium at
% the nodes. The assumption is made that the statically indeterminate
% structure can be simplified in this manner, which provides enough
% accuracy at this analysis level

zero = zeros(length(Sections.x0)-1,1);

% if trapezoid is present, forces are calculated

if hasTrapezoid
    r1 = obj.AvgValues(Sections.r1);
    r2 = obj.AvgValues(Sections.r2);
    r3 = obj.AvgValues(Sections.r3);
    
    h2 = obj.AvgValues(Sections.h2);

    yy_floor = obj.AvgValues(Sections.w);
    wc = obj.AvgValues(Sections.w2);
    
    beta = atan((yy_floor-wc)./h2);
    
    %% Determine Ceiling and Wall Loads
    chi = acos(wc./r1);
    phi = pi/2-chi;

    N1x = s.Lineload.HoopDirection.Arc1.*cos(phi);
    N1y = s.Lineload.HoopDirection.Arc1.*sin(phi);
    N2x = s.Lineload.HoopDirection.Arc2.*cos(phi);
    N2y = s.Lineload.HoopDirection.Arc2.*sin(phi);

    Nwy = N1y - N2y;
    Nw = Nwy./cos(beta);
    Nwx = sin(beta).*Nw;

    Nc = -(N1x - N2x - Nwx);
    %% Determine Floor Load
    gg = acos(yy_floor./r3);
    delta = pi/2-gg;

    N2x = s.Lineload.HoopDirection.Arc2.*cos(delta);
    N2y = s.Lineload.HoopDirection.Arc2.*sin(delta);
    N3x = s.Lineload.HoopDirection.Arc3.*cos(delta);
    N3y = s.Lineload.HoopDirection.Arc3.*sin(delta);

    Nf = -(- N2x + N3x + Nwx);

    Wall = Nw;%./(2*thickness2.Wall.Facings);
    Ceiling = Nc;%./(2*thickness2.Ceiling.Facings);
    Floor = Nf;%./(2*thickness2.Floor.Facings);
else
    % If no trapezoid is present, no lateral forces act on the ceiling
    % floor and walls due to pressurization
    Ceiling = zero;
    Wall = zero;
    Floor = zero;
end

% The floor and ceiling runs in the lateral direction, therefore a factor
% sin(angle) is applied.
s.Lineload.LatDirection.Ceiling = Ceiling';
s.Lineload.LatDirection.Wall    = Wall';
s.Lineload.LatDirection.Floor   = Floor';
end
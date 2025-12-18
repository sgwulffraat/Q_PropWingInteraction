function Loadcases = getLoadcases(obj, LoadsMembers, Thickness)
%GETLOADCASES Write load case information to a generic loadcase structure in the
%object

Mass = obj.LoadcaseDefs.Mass;
Loadfactor = obj.LoadcaseDefs.Loadfactor;
Pressure = obj.LoadcaseDefs.Pressure*1.15;
WingBending = obj.LoadcaseDefs.WingBending;
% SafetyFactor = obj.LoadcaseDefs.SafetyFactor;
FlightPhase = obj.LoadcaseDefs.FlightPhase;

NumLoadCases = numel(Mass);

%% ------- Trapezoid -------

% Lateral lineloads acting on the trapezoid structure
Sections = obj.Sections;
NumSections = length(Sections.x0)-1;
zero = zeros(NumSections,length(WingBending));

TotalWingBending.Ceiling = zero;
TotalWingBending.Wall    = zero;
TotalWingBending.Floor   = zero;

for i = 1:length(WingBending) % loadcase
    for j = 1:length(WingBending{i}) % contribution
        TotalWingBending.Ceiling(:,i) = TotalWingBending.Ceiling(:,i) + WingBending{i}{j}.Ceiling;
        TotalWingBending.Wall(:,i)    = TotalWingBending.Wall(:,i) + WingBending{i}{j}.Wall;
        TotalWingBending.Floor(:,i)   = TotalWingBending.Floor(:,i) + WingBending{i}{j}.Floor;
    end
end

[a,b] = meshgrid(Pressure/1.5,    obj.Loads.Pressurization.UnitPressure.Lineload.LatDirection.Ceiling);
Ceiling.Lat.Lineload = a.*b + TotalWingBending.Ceiling;
[a,b] = meshgrid(Pressure/1.5,  obj.Loads.Pressurization.UnitPressure.Lineload.LatDirection.Wall);
Wall.Lat.Lineload = a.*b + TotalWingBending.Wall;
[a,b] = meshgrid(Pressure/1.5,  obj.Loads.Pressurization.UnitPressure.Lineload.LatDirection.Floor);
Floor.Lat.Lineload = a.*b + TotalWingBending.Floor;

% Longitudinal stresses acting on the trapezoid structure
Ceiling.Long.Lineload = LoadsMembers.MembersLongitudinal.MaxUnitStress.Ceiling.*repmat(2*Thickness.Ceiling.Facings,1,NumLoadCases);

% Wall
Wall.Long.Lineload = LoadsMembers.MembersLongitudinal.MaxUnitStress.Wall.*repmat(2*Thickness.Wall.Facings,1,NumLoadCases);

% Floor
Floor.Long.Lineload = LoadsMembers.MembersLongitudinal.MaxUnitStress.Floor.*repmat(2*Thickness.Floor.Facings,1,NumLoadCases);

% Transverse lineloads acting on the trapezoid
Ceiling.Trans.Lineload  = repmat(obj.Loads.Transverse.Ceiling,1,length(Mass));
Wall.Trans.Lineload     = repmat(obj.Loads.Transverse.Wall   ,1,length(Mass));
Floor.Trans.Lineload    = repmat(obj.Loads.Transverse.Floor  ,1,length(Mass));

% Shearflow acting on the trapezoid
% Ceiling
Ceiling.Shear.Shearflow = LoadsMembers.MembersShear.UnitShearflow.Ceiling;

% Wall
Wall.Shear.Shearflow = LoadsMembers.MembersShear.UnitShearflow.Wall;

% Floor
Floor.Shear.Shearflow = LoadsMembers.MembersShear.UnitShearflow.Floor;

%% ------- Skin maximum -------
% Longitudinal lineloads acting on the stiffened skin due to pressurization

% Arc 1
[a,b] = meshgrid(Pressure/1.5,obj.Loads.Pressurization.UnitPressure.Lineload.LongDirection.Arc1);
arc1longpres = a.*b; % Lineload due to pressure in longitudinal direction

% Arc 2
[a,b] = meshgrid(Pressure/1.5,obj.Loads.Pressurization.UnitPressure.Lineload.LongDirection.Arc2);
arc2longpres = a.*b; % Lineload due to pressure in longitudinal direction

% Arc 3
[a,b] = meshgrid(Pressure/1.5,obj.Loads.Pressurization.UnitPressure.Lineload.LongDirection.Arc3);
arc3longpres = a.*b; % Lineload due to pressure in longitudinal direction

% Longitudinal lineloads acting on the stiffened skin due to bending

% Arc 1
arc1longbend = LoadsMembers.MembersLongitudinal.MaxUnitStress.Arc1.*repmat(Thickness.Arc1.Skin+Thickness.Arc1.Stringer,1,NumLoadCases);

% Arc 2
arc2longbend = LoadsMembers.MembersLongitudinal.MaxUnitStress.Arc2.*repmat(Thickness.Arc2.Skin+Thickness.Arc2.Stringer,1,NumLoadCases);

% Arc 3
arc3longbend = LoadsMembers.MembersLongitudinal.MaxUnitStress.Arc3.*repmat(Thickness.Arc3.Skin+Thickness.Arc3.Stringer,1,NumLoadCases);

Arc1.Long.MaxLineload = arc1longpres + arc1longbend;
Arc2.Long.MaxLineload = arc2longpres + arc2longbend;
Arc3.Long.MaxLineload = arc3longpres + arc3longbend;

% Hoop lineloads acting on the stiffened skin due to pressurization
[a,b] = meshgrid(Pressure/1.5,  obj.Loads.Pressurization.UnitPressure.Lineload.HoopDirection.Arc1);
Arc1.Hoop.MaxLineload = a.*b;
[a,b] = meshgrid(Pressure/1.5,  obj.Loads.Pressurization.UnitPressure.Lineload.HoopDirection.Arc2);
Arc2.Hoop.MaxLineload = a.*b;
[a,b] = meshgrid(Pressure/1.5,  obj.Loads.Pressurization.UnitPressure.Lineload.HoopDirection.Arc3);
Arc3.Hoop.MaxLineload = a.*b;

% Shearflow acting on the stiffened skin
Arc1.Shear.MaxShearflow = LoadsMembers.MembersShear.UnitShearflow.Arc1;

Arc2.Shear.MaxShearflow = LoadsMembers.MembersShear.UnitShearflow.Arc2;

Arc3.Shear.MaxShearflow = LoadsMembers.MembersShear.UnitShearflow.Arc3;

%% Write to object
Loadcases.Ceiling = Ceiling;
Loadcases.Wall = Wall;
Loadcases.Floor = Floor;

Loadcases.Arc1 = Arc1;
Loadcases.Arc2 = Arc2;
Loadcases.Arc3 = Arc3;
end
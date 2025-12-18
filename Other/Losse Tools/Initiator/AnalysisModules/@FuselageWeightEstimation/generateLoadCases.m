function obj = generateLoadCases( obj )

AeroData = obj.AircraftAeroData;

%% Gust load
%CLa = obj.AircraftAeroData.Derivatives.CLa;
CLa = AeroData.DesignCruise.Cruise.Derivatives.CLa;
V = obj.Aircraft.Requirements.CruiseSpeed;
alt = obj.Aircraft.Requirements.Altitude;

alt_feet = alt*3.2808399;
gust_decay = (25-50)/30000;
gust_vel = (gust_decay*(alt_feet-20000) + 50)/3.2808399;

% Longitudinal gust
wingPart = obj.Aircraft.findPart('MainWing');
if isa(wingPart,'BoxWing')
    mainwing = wingPart.FrontWing.equivalentWing;
else
    mainwing = wingPart.equivalentWing;
end
c = mainwing.MAC;
A = mainwing.S;
WeightData = obj.AircraftWeightData;
W = WeightData.Total.MTOM;
cruiseAtmos = Atmosphere(alt);
rho = cruiseAtmos.Density;

mu = 2*W/(A*rho*9.81*CLa*c);
kg = 0.88*mu/(5.3+mu);
n_change = kg*CLa*0.5*rho*V*gust_vel/(W/A);
n_gust = [1+n_change; 1-n_change];

% Lateral gust -- Need yaw moment of intertia (can compute with mass
% distribution respective to transverse axis

% AllParts = obj.Aircraft.findPart('allparts');
% Lv = 0;
% 
% for i = 1:length(AllParts)
%     if isa(AllParts{i},'VerticalTail');
%         CurrentPart = AllParts{i};
%         EqTail = CurrentPart.equivalentWing;
%         
%     end
% end


%% Total mass of the aircraft
MTOM = obj.AircraftWeightData.Total.MTOM;
MLM = obj.AircraftWeightData.Total.MLM;
MZFW = obj.AircraftWeightData.Total.ZFM;

Mass(1) = MTOM;
Mass(2) = MZFW;
Mass(3) = MTOM;
Mass(4) = MZFW;
Mass(5) = MTOM;
Mass(6) = MZFW;
Mass(7) = MTOM;
Mass(8) = MZFW;
Mass(9) = MLM;
Mass(10) = MLM;
Mass(11) = MZFW;
Mass(12) = MZFW;
Mass(13) = MTOM;

%% Load factor 
Loadfactor(1) = obj.ModuleInput.MaxLoadFactor;
Loadfactor(2) = obj.ModuleInput.MaxLoadFactor;
Loadfactor(3) = obj.ModuleInput.MinLoadFactor;
Loadfactor(4) = obj.ModuleInput.MinLoadFactor;
Loadfactor(5) = obj.ModuleInput.MaxLoadFactor;
Loadfactor(6) = obj.ModuleInput.MaxLoadFactor;
Loadfactor(7) = obj.ModuleInput.MinLoadFactor;
Loadfactor(8) = obj.ModuleInput.MinLoadFactor;
Loadfactor(9) = obj.ModuleInput.LandingLoadFactor;
Loadfactor(10)= obj.ModuleInput.LandingLoadFactor;
Loadfactor(11) = n_gust(1);
Loadfactor(12) = n_gust(2);
Loadfactor(13) = 1.0;

%% Pressure in the cabin
Pressure(1) = obj.Loads.DifferentialPressure.Cruise;
Pressure(2) = obj.Loads.DifferentialPressure.Cruise;
Pressure(3) = obj.Loads.DifferentialPressure.Cruise;
Pressure(4) = obj.Loads.DifferentialPressure.Cruise;
Pressure(5) = 0;
Pressure(6) = 0;
Pressure(7) = 0;
Pressure(8) = 0;
Pressure(9) = obj.Loads.DifferentialPressure.Landing;
Pressure(10)= 0;
Pressure(11) = obj.Loads.DifferentialPressure.Cruise;
Pressure(12) = obj.Loads.DifferentialPressure.Cruise;
Pressure(13) = obj.Loads.DifferentialPressure.Cruise;

%% Wing bending at unit load factor

MaxFW  = obj.Loads.Lateral.MaxFuelWeightBending.Lineload;       % MaxFW = maximum fuel weight
MinFW  = obj.Loads.Lateral.MinFuelWeightBending.Lineload;       % MinFW = minimum fuel weight
MaxWW = obj.Loads.Lateral.StructureWeightBending.Lineload;      % MaxWW = maximum wing weight
MinWW = obj.Loads.Lateral.WingWeightBending.Lineload;           % MinWW = minimum wing weight
Aero  = obj.Loads.Lateral.AeroBending.Lineload;                 % Aero  = aerodynamic load

WingBending{1} = {MaxWW,MaxFW,Aero};
WingBending{2} = {MaxWW,MinFW,Aero};
WingBending{3} = {MaxWW,MaxFW,Aero};
WingBending{4} = {MaxWW,MinFW,Aero};
WingBending{5} = {MaxWW,MaxFW,Aero};
WingBending{6} = {MaxWW,MinFW,Aero};
WingBending{7} = {MaxWW,MaxFW,Aero};
WingBending{8} = {MaxWW,MinFW,Aero};
WingBending{9} = {MaxWW,MinFW};
WingBending{10}= {MaxWW,MinFW};
WingBending{11} = {MaxWW,MinFW,Aero};
WingBending{12} = {MaxWW,MinFW,Aero};
WingBending{13} = {MaxWW,MaxFW,Aero};

% %% Safety factor
% SafetyFactor(1) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(2) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(3) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(4) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(5) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(6) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(7) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(8) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(9) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(10)= obj.ModuleInput.SafetyFactor;
% SafetyFactor(11) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(12) = obj.ModuleInput.SafetyFactor;
% SafetyFactor(13) = obj.ModuleInput.SafetyFactor;

%% Flight phase
FlightPhase{1} = 'Cruise';
FlightPhase{2} = 'Cruise';
FlightPhase{3} = 'Cruise';
FlightPhase{4} = 'Cruise';
FlightPhase{5} = 'Cruise';
FlightPhase{6} = 'Cruise';
FlightPhase{7} = 'Cruise';
FlightPhase{8} = 'Cruise';
FlightPhase{9} = 'Landing';
FlightPhase{10}= 'Landing';
FlightPhase{11} = 'Cruise';
FlightPhase{12} = 'Cruise';
FlightPhase{13} = 'Cruise';

%% Lateral Aero Forces
LatAero{1} = 'none';
LatAero{2} = 'none';
LatAero{3} = 'none';
LatAero{4} = 'none';
LatAero{5} = 'none';
LatAero{6} = 'none';
LatAero{7} = 'none';
LatAero{8} = 'none';
LatAero{9} = 'none';
LatAero{10}= 'none';
LatAero{11} = 'none';
LatAero{12} = 'none';
LatAero{13} = 'yes';

obj.LoadcaseDefs.Mass = Mass;
obj.LoadcaseDefs.Loadfactor = Loadfactor;
obj.LoadcaseDefs.Pressure = Pressure;
obj.LoadcaseDefs.WingBending = WingBending;
% obj.LoadcaseDefs.SafetyFactor = SafetyFactor;
obj.LoadcaseDefs.FlightPhase = FlightPhase;
obj.LoadcaseDefs.LatAero = LatAero;

% Longitudinal moment along the fuselage length during cruise for all load
% cases
[a,b] = meshgrid(strcmp(FlightPhase,'Cruise').*Loadfactor,  obj.Loads.TotalLongitudinal.Cruise.Moment);
AbsoluteMomentCruise = a.*b;

% Longitudinal moment along the fuselage length during landing for all load
% cases
[a,b] = meshgrid(strcmp(FlightPhase,'Landing').*Loadfactor,  obj.Loads.TotalLongitudinal.Landing.Moment);
AbsoluteMomentLanding = a.*b;

% Merge both arrays
AbsoluteMoment = AbsoluteMomentCruise + AbsoluteMomentLanding;

% Write to loadcases structure
obj.Loadcases.Total.Moment = AbsoluteMoment;

% Longitudinal shear along the fuselage length during cruise for all load
% cases
[a,b] = meshgrid(strcmp(FlightPhase,'Cruise').*Loadfactor,  obj.Loads.TotalLongitudinal.Cruise.Shear);
AbsoluteShearCruise = a.*b;

% Longitudinal moment along the fuselage length during landing for all load
% cases
[a,b] = meshgrid(strcmp(FlightPhase,'Landing').*Loadfactor,  obj.Loads.TotalLongitudinal.Landing.Shear);
AbsoluteShearLanding = a.*b;

% Merge both arrays
AbsoluteShear = AbsoluteShearCruise + AbsoluteShearLanding;

% Write to loadcases structure
obj.Loadcases.Total.Shear = AbsoluteShear;

% Longitudinal moment along the fuselage length during cruise for all load
% cases
[a,b] = meshgrid(strcmp(LatAero,'yes').*Loadfactor,  obj.Loads.TotalLongitudinal.Cruise.SideMoment);
SideMomentCruise = a.*b;

% Write to loadcases structure
obj.Loadcases.Total.SideMoment = SideMomentCruise;

% Longitudinal shear along the fuselage length during cruise for all load
% cases
[a,b] = meshgrid(strcmp(LatAero,'yes').*Loadfactor,  obj.Loads.TotalLongitudinal.Cruise.SideShear);
SideShearCruise = a.*b;

obj.Loadcases.Total.SideShear = SideShearCruise;

%% Plot for debugging purposes
FuselagePart = obj.Aircraft.findPart('Fuselage');

Sections = obj.Sections;
x0 = Sections.x0;
FuselageSectionsCentroid = (x0+FuselagePart.Position(1))';

obj.Controller.getFigure(102);
clf
hold on;
h1 = plot(FuselageSectionsCentroid,AbsoluteMoment);
title('Longitudinal bending moment acting on the fuselage');
xlabel('Longitudinal position of the fuselage section [m]')
ylabel('Longitudinal bending moment [Nm]');
legend('1','2','3','4','5','6','7','8','9','10','11','12','13');
obj.Controller.getFigure(103);
clf
hold on;
h2 = plot(FuselageSectionsCentroid,AbsoluteShear);
title('Longitudinal shear force acting on the fuselage');
xlabel('Longitudinal position of the fuselage section [m]')
ylabel('Longitudinal shear force [N]');
legend('1','2','3','4','5','6','7','8','9','10','11','12','13');
% obj.Controller.getFigure(104);
% hold on;
% h3 = plot(FuselageSectionsCentroid,SideMomentCruise);
% title('Lateral bending moment acting on the fuselage');
% xlabel('Longitudinal position of the fuselage section [m]')
% ylabel('Lateral bending moment [Nm]');
% legend('1','2','3','4','5','6','7','8','9','10','11','12','13');
% obj.Controller.getFigure(105);
% hold on;
% h4 = plot(FuselageSectionsCentroid,SideShearCruise);
% title('Lateral shear force acting on the fuselage');
% xlabel('Longitudinal position of the fuselage section [m]')
% ylabel('Lateral shear force [N]');
% legend('1','2','3','4','5','6','7','8','9','10','11','12','13');

cm = colormap('parula');
markers = {'o','<','+','s','*','d','x','^','v','p','>','h'};
markerindex = [4,6,8];
for i = 1:13
   h1(i).Color = cm(1+(i-1)*4,:);
   h2(i).Color = cm(1+(i-1)*4,:);
   h3(i).Color = cm(1+(i-1)*4,:);
   h4(i).Color = cm(1+(i-1)*4,:);
   if i > 1
       h1(i).Marker = markers{i-1};
       h2(i).Marker = markers{i-1};
       h3(i).Marker = markers{i-1};
       h4(i).Marker = markers{i-1};
   end
   if mod(i,2) == 0
       h1(i).LineStyle = '--';
       h2(i).LineStyle = '--';
       h3(i).LineStyle = '--';
       h4(i).LineStyle = '--';
   end
   if any(markerindex == i)
       h1(i).MarkerSize = 10;
       h2(i).MarkerSize = 10;
       h3(i).MarkerSize = 10;
       h4(i).MarkerSize = 10;
   end
end

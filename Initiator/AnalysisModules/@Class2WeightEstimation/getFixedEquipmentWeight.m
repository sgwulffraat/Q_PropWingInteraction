function [Results,WingGroup] = getFixedEquipmentWeight(obj,Method)
% Function determining the fixed equipment weight using either Raymer, GD
% or Torenbeek. (D. Decloedt,2015)

% Hardcoded
Kfc = 0.64;                                                                 % 0.44 for unpowered flight controls, 0.64 for powered flight controls
Kr = 1.0;                                                                   % 1.33 if reciprocating, else 1.0
Nf = 5.5;                                                                   % Number of functions performed by controls, (typically 4-7)
Nm = 1 ;                                                                    % Number of mechanical functions, (typically 0-2)
CSFraction = 0.1;                                                           % Percentage of wing area used for control surfaces
CabinFraction = 0.7;                                                        % Fraction of cabin volume of fuselage volume
Rkva = 50;                                                                  % System electrical rating, kv.A (typical 40-60 for transports, 110-160 for fighters & bombers)
Ry = 0.33;                                                                  % Radius of gyration 4 wing mounted engined transport
g = m2ft(9.81);                                                             % Gravitational acceleration [ft/s^2]
APUfraction = 0.008;                                                        % Percentage of gross weight for APU (empirical trendline in Data/ACDatabase.xlsx)
Wuav = 1100;                                                                % Uninstalled avionics weight [lbs] (typically 800-1400 lb)
RegionalTransportRangeLimit = 2000;                                         % Aircraft with a range below 2000 nm will be considered regional transport
Paintfactor = 0.0045;                                                       % Between 0.003 and 0.006

if ~isnan(obj.Controller.getSetting('HasSlats'))
    slats = obj.Controller.getSetting('HasSlats');
else
    slats = false;
end
if ~isnan(obj.Controller.getSetting('HasLiftDumpers'))
    liftDumpers = obj.Controller.getSetting('HasLiftDumpers');
else
    liftDumpers = false;
end

% Call Wing, Fuselage, Engine
MainWingParts = obj.Aircraft.findPart('MainWing',true);
FuselagePart = obj.Aircraft.findPart('Fuselage');
EngineParts = obj.Aircraft.findPart('Engine');

% Determine fuselage CG
FuselageCG = obj.MethodResults.Parts.(removeSpaces(FuselagePart.Name)).CG;

% Determine divespeed
Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
VD              =   obj.Controller.getSetting('DiveMachFactor')*CruiseAirspeed; % Divespeed [m/s]
Density         =   Flow.Density;                                           % [kg/m^3]
Qd              =   pa2psf(0.5*((1.225+Density)/2)*VD^2);                   % [psf]

% Variables
Bw = m2ft(obj.Aircraft.Reference.Span);                                     % Wing span [ft]
Lf = m2ft(FuselagePart.Length);                                             % Total fuselage length [ft]
La = Lf;                                                                    % Electrical routing distance, generators to avionics to cockpit, ft
Lc = FuselagePart.Cabins{1}.x(end);
Nc = obj.Controller.getSetting('NumberOfCrew');                             % Number of crew
Npax = obj.Aircraft.Requirements.MaxPax;                                    % Number of passengers
Np = Nc + Npax;                                                             % Number of personnel onboard (crew and passengers)
%edit for dist. prop
totNen = length(EngineParts);                                               % Number of engines
% find all engine motor components
turbines = cell(1,totNen);
electrics = cell(1,totNen);
generators = cell(1,totNen);
turboprops = cell(1,totNen);

for e = 1:totNen
    turbines{e} = double(arrayfun(@(p) strcmp(p.Type,'Turbine'),EngineParts{e}.Motor));
    electrics{e} = double(arrayfun(@(p) strcmp(p.Type,'Electric'),EngineParts{e}.Motor));
    generators{e} = double(arrayfun(@(p) strcmp(p.Type,'Generator'),EngineParts{e}.Motor));
    turboprops{e} = double(arrayfun(@(p) strcmp(p.Type,'TurboProp'),EngineParts{e}));
end

% find total number of turbines, electric motors and generators
noTurb = sum(cell2mat(turbines));
% noElec = sum(cell2mat(electrics));
% noGen = sum(cell2mat(generators));
noTurboProp = sum(cell2mat(turboprops));

Nen = noTurb;                                                 
Ngen = Nen;                                                                 % Number of generators for raymer equation => = Number of turbine engines
if noTurboProp>0
    Ktp = 0.793;
else
    Ktp = 1.0;
end
R = km2nm(obj.Controller.Aircraft.Requirements.Range);                      % Range [nm]
if MainWingParts{1}.Symmetric
    Scs = m2ft(CSFraction*MainWingParts{1}.surfaceArea/2*...                % Control surface area [ft^2]
        length(MainWingParts),2);
else
    Scs = m2ft(CSFraction*MainWingParts{1}.surfaceArea*...                  % Control surface area [ft^2]
        length(MainWingParts),2);
end
        
if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    Vpr = FuselagePart.Surface.Center.volume;
else
    Vpr = m2ft(FuselagePart.Volume,3)*CabinFraction;                        % Volume of passenger cabin, ft^3   
end

Wdg = kg2lb(obj.WeightResults.HarmonicMission.MTOM);                        % Gross design mass [lbs]
Vp = 0;                                                                     % Self Sealing "protected" tanks volume [gal]
If = Lf^2*Wdg*Ry^2/4/g;                                                     % Yawing moment of inertia lb-ft^2 (see Chap. 16) [Roskam Part VII H2 p43, Part V H3, Part V H10]

% Fuel volumes
GeomRes = obj.Controller.getModuleResults('GeometryEstimation');
Fuel = GeomRes.FuelGeometric;
Nt = length(Fuel.Vs);
Vf = l2gal(Fuel.TotalFV*1000);                                              % Fuel tank volume [gal]
Vi = Vf;                                                                    % Integral Tank Volume [gal]

% Run various methods
switch Method
    case 'Raymer'
        % Fuel System
        Wfs = 2.405*Vf^0.606 * (1 + Vi/Vf)^-1.0 *(1 + Vp/Vf)*Nt^0.5;
        Results.FuelSystem.Mass = lb2kg(Wfs);
        Results.FuelSystem.CG = Fuel.TotalCG;
        WingGroup.FuelSystem.Mass = lb2kg(Wfs);
        WingGroup.FuelSystem.CG = Fuel.TotalCG;
        % Flightcontrols
        Results.FlightControls.Mass = lb2kg(145.9*Nf^0.554*(1+Nm/Nf)^-1*...
            Scs^0.2*(If*10^-6)^0.07);                                       
        Results.FlightControls.CG = FuselageCG;
        % APU
        Wapu=0.0014*lb2kg(Wdg)+32.686;                                      % Uninstalled APU mass [kg]
        Results.APU.Mass = 2.2*Wapu;
        Results.APU.CG =  FuselageCG;
        % Instruments
        Results.Instruments.Mass = lb2kg(4.509*Kr*Ktp*Nc^0.541*Nen*...
            (Lf+Bw)^0.5);
        Results.Instruments.CG = FuselageCG;
        % Hydraulics 
        Results.Hydraulics.Mass = lb2kg(0.2673*Nf*(Lf+Bw)^0.937);
        Results.Hydraulics.CG = FuselageCG;
        % Electrical
        Results.Electrical.Mass = lb2kg(7.291*Rkva^0.782*La^0.346*Ngen^0.10);
        Results.Electrical.CG = FuselageCG;
        % Avionics
        Results.Avionics.Mass = lb2kg(1.73*Wuav^0.983);
        Results.Avionics.CG = FuselageCG;
        % Airconditioning
        Results.Airconditioning.Mass = lb2kg(62.36*Np^0.25* ...
            (Vpr/1000)^0.604*Wuav^0.1);
        Results.Airconditioning.CG = FuselageCG;
        % Anti-Ice
        Results.AntiIce.Mass = lb2kg(0.002*Wdg);
        Results.AntiIce.CG = FuselageCG;
        % Handling-Gear
        Results.HandlingGear.Mass = lb2kg(3*10 ^-4*Wdg);
        Results.HandlingGear.CG = FuselageCG;
    case 'GD'
        % FuelSystem                                                        (Wet wing is assumed)
        Wfs = 80*(Nen+Nt-1)+15*Nt^0.5*Vf^0.333;
        Results.FuelSystem.Mass = lb2kg(Wfs);
        Results.FuelSystem.CG = Fuel.TotalCG;
        WingGroup.FuelSystem.Mass = lb2kg(Wfs);
        WingGroup.FuelSystem.CG = Fuel.TotalCG;
        % Flightcontrols
        Results.FlightControls.Mass = lb2kg(56.01*(Wdg*Qd*10^-5)^0.576);
        Results.FlightControls.CG = FuselageCG;
        % Instrumentation
        Wi = Nc*(15+0.0032*(Wdg/1000))+Nen*(5+0.006*(Wdg/1000))+...
            0.15*(Wdg/1000)+ 0.012*Wdg;
        Results.Instrumentation.Mass = lb2kg(Wi);
        Results.Instrumentation.CG = FuselageCG;
        % Electrical
        Results.Electrical.Mass = lb2kg(1163*(kg2lb(Wfs+Wi) ...
            /1000)^0.506);
        Results.Electrical.CG = FuselageCG;
        % Airconditioning, Pressurization and Anti-Ice
        Results.AircoPressurizationAntiIce.Mass = lb2kg(469*(Vpr*...
            (Nc+Npax)/10000)^0.419);
        Results.AircoPressurizationAntiIce.CG = FuselageCG;
        % Oxygen
        Results.Oxygen.Mass = lb2kg(7*(Nc+Npax)^0.702);
        Results.Oxygen.CG = FuselageCG;
        % APU
        Results.APU.Mass = lb2kg(APUfraction*Wdg);
        Results.APU.CG = [FuselagePart.Length-3 FuselageCG(2) FuselageCG(3) ];%assumed at 3m before end of tail cone
        % Paint
        Results.Paint.Mass = lb2kg(Paintfactor*Wdg);
        Results.Paint.CG = FuselageCG;
        
    case 'Torenbeek'
        % FuelSystem                                                        (Wet wing is assumed)
        Wfs = 80*(Nen+Nt-1)+15*Nt^0.5*Vf^0.333;
        Results.FuelSystem.Mass = lb2kg(Wfs);
        Results.FuelSystem.CG = Fuel.TotalCG;
        WingGroup.FuelSystem.Mass = lb2kg(Wfs);
        WingGroup.FuelSystem.CG = Fuel.TotalCG;
        % Flightcontrols (surface controls!, not hydraulics/pneumatics)
        if slats
            Kfc = 1.2*Kfc;
        end
        if liftDumpers
            Kfc = 1.15*Kfc;
        end
        Results.FlightControls.Mass = lb2kg(Kfc*Wdg^(2/3));
        Results.FlightControls.CG = FuselageCG;
        % Instrumentation, Avionics and Electronics
        if R <= RegionalTransportRangeLimit
            Results.Instrumentation.Mass = lb2kg(120+20*Nen+0.006*Wdg);
        else
            Results.Instrumentation.Mass = lb2kg(0.575*Wdg^0.556*R^0.25);
        end
        Results.Instrumentation.CG = FuselageCG;
        % Hydraulics /pneumatics
        Results.Hydraulics.Mass = lb2kg(0.015*Wdg + 600); %powered controls, triplex system
        Results.Hydraulics.CG = FuselageCG;
        % Electrical
%         Results.Electrical.Mass = lb2kg(10.8*Vpr^0.7*(1-0.018*Vpr^0.35));
        Results.Electrical.Mass = lb2kg(0.3*Vpr^0.7);   
        Results.Electrical.CG = FuselageCG;
        
        % Airconditioning, Pressurization and Anti-Ice
        Results.AircoPressurizationAntiIce.Mass = lb2kg(6.75*(Lc)^1.28);
        Results.AircoPressurizationAntiIce.CG = FuselageCG;
        
        % APU
        Results.APU.Mass = lb2kg(APUfraction*Wdg);
        Results.APU.CG = [FuselagePart.Length-1.5 FuselageCG(2) FuselageCG(3) ];%assumed at 1.5m before end of tail cone
        % Paint
        Results.Paint.Mass = lb2kg(Paintfactor*Wdg);
        Results.Paint.CG = FuselageCG;
        
        hybSys = obj.Controller.getSetting('HybridSystems');
        % If hybridisation of systems is enabled the electrical system is mostly taken by the hybrid system
        % there is no need for an APU and the flight controls are electrified giving ~20% mass reduction
        % !!! This is all assumed - M. Brown
        if ~isnan(hybSys) && hybSys
            Results.Electrical.Mass = 0.2 * Results.Electrical.Mass;
            Results = rmfield(Results,'APU');
            Results.FlightControls.Mass = 0.8 * Results.FlightControls.Mass;
        end
end
end
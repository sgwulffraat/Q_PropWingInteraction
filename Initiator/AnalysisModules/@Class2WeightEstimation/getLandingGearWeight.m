function [results, wingGroup] = getLandingGearWeight(obj)
%GETLANDINGGEARWEIGHT
% This method only supports the tricycle layout with 2 or 4 main struts. 
% The aircraft can be conventional or unconventional.
% The aircraft is assumed to be composed of a single aircraft fuselage and
% one or two wing parts.

% HARDCODED
% Boundary between empirical data for dbNwheels at "mean + 1.5*std"

%% Constants

Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');
Engines = obj.Aircraft.findPart('Engine');

MTOM = obj.WeightResults.HarmonicMission.MTOM;
DLM = obj.WeightResults.HarmonicMission.DLM;

NoseGearLoad(1) = obj.Controller.getSetting('MinNoseGearLoad');
NoseGearLoad(2) = obj.Controller.getSetting('MaxNoseGearLoad');
Stowage.MG = obj.Controller.getSetting('MainGearStowage');
Stowage.NG = obj.Controller.getSetting('NoseGearStowage');
theta = obj.Controller.getSetting('ScrapeAngleLOF');
beta = 15; % minimum angle of line connecting CG and landing gear

KneelingGear = false; % For future implementation/use

if KneelingGear
    Kmp = 1.126;
    Knp = 1.15;
else
    Kmp = 1;
    Knp = 1;
end

ATM = Atmosphere(0);
StallSpeedLanding = sqrt(DLM * ATM.Gravity * 2 / ...
  (obj.Aircraft.Reference.Area * ATM.Density * obj.Aircraft.PerformanceParameters.CLmaxLanding)); % [m/s]

Wl = kg2lb(DLM);
Vstall = ms2kts(StallSpeedLanding);
Nl = 1.2 + 1; % landing load factor at cg

%% Determine number of main gear wheels from statistics

DatabaseHandle = obj.Controller.getModuleHandle('Database');
dbMTOM = DatabaseHandle.getReferenceAircraft('MTOM');
dbNwheels = DatabaseHandle.getReferenceAircraft('Nwheels');

C = unique(dbNwheels);
for idx = 1:length(C)-1
   wheelSet = C(idx + 1);
   MTOMSet = dbMTOM(dbNwheels==wheelSet);
   MTOMSetMinNext = min(MTOMSet);
   if MTOM > (MTOMSetMinNext) % HARDCODED BOUNDARY
       if wheelSet == C(end)
           Nwheels = wheelSet;
           break
       else
           continue
       end
   else
       Nwheels = C(idx);
       break
   end
end

% Tyre properties (Raymer, table 11.1 on page 233)
TyreDiameter =  2.54e-2 * 1.63 * (kg2lb(MTOM) * 0.9 / Nwheels) ^ 0.315;
TyreThickness = 2.54e-2 * 0.1043 * (kg2lb(MTOM) * 0.9 / Nwheels) ^ 0.480;


%% Determine number of struts
% Changes in MTOM might cause the number of main gear wheels to jump, with
% either 2 or 4 struts (2 struts can only carry 12 wheels). 4 struts might
% produce a lighter design, as 2 out of 4 can be placed on the fuselage,
% which reduces MTOM. This MTOM reduction might cause <12 wheels, leading
% to a heavier design. To prevent this alternating problem, this section
% calculates the lightest design between 2 or 4 struts.

% MainGears(1) is on the wing, MainGears(2) on the fuselage. Each field is
% a separate strut, which will be mirrored in obj.createLandingGear.

% Possible layouts
[Layouts,forcefuselage] = obj.getLandingGearLayout(Nwheels);
% Some Nwheels have no feasible layouts, so more wheels are used
Nwheels = sum(Layouts(1).wheels);

% Calculate all options
nLayouts = length(Layouts);
MGmasslist = zeros(1,nLayouts);
NGmasslist = zeros(1,nLayouts);
GearResults = cell(1,nLayouts);
for i = 1:nLayouts
    layout = Layouts(i);
    Nstruts = layout.struts;
    
    % Placement types of the main gear
    if forcefuselage
        placement = 'fuselage'; % Only on the fuselage
    elseif layout.struts == 2
        placement = 'wing'; % Only on the wing
    else
        placement = 'both'; % On both
    end
    
    Nunique = ceil(layout.struts/2);
    for j = 1:Nunique
        MainGears(j).Nwheels = layout.wheels(j);
        if MainGears(j).Nwheels < 2
            MainGears(j).NWheelsPerRow = 1;
        else
            MainGears(j).NWheelsPerRow = 2;
        end
        MainGears(j).NRows = MainGears(j).Nwheels/MainGears(j).NWheelsPerRow;
        
        MainGears(j).TyreDiameter = TyreDiameter;
        MainGears(j).TyreThickness = TyreThickness;
        
        MainGears(j).Position = [0 0 0];
    end
    
    NoseGear.Position = [0 0 0];
    
    % Optimize gear for 'Nstruts'
    [MainGears,NoseGear] = obj.getLandingGearPosition(MainGears,NoseGear,Wing,Fuselage,Engines,Stowage,placement,beta,theta,NoseGearLoad);
    
    NoseGear.NWheelsPerRow = max(MainGears.NWheelsPerRow);
    NoseGear.Nwheels = NoseGear.NWheelsPerRow; % Only 1 row

    %% Weights
    Ln = m2in(NoseGear.Length);
    Lm = m2in(mean(arrayfun(@(gears) gears.Length,MainGears)));

    % Raymer method
%     MGmasslist(i) = lb2kg(0.0106 * Kmp * Wl^0.888 * Nl^0.25 * Lm^0.4 * ...
%         Nwheels^0.321 * Nstruts^-0.5 * Vstall^0.1);
%     NGmasslist(i) = lb2kg(0.032*Knp*Wl^0.646 * Nl^0.2 * Ln^0.5 * NoseGear.Nwheels^0.45);
    
    % Store result
    GearResults{i}.MG = MainGears;
    GearResults{i}.NG = NoseGear;
end

% Select lightest overal configuration
[~,optimum] = min(MGmasslist+NGmasslist);
% mainGearMass = MGmasslist(optimum);
% noseGearMass = NGmasslist(optimum);
MainGears = GearResults{optimum}.MG;
NoseGear  = GearResults{optimum}.NG;

NoseGear.TyreDiameter = TyreDiameter;
NoseGear.TyreThickness = TyreThickness;


%%Torenbeek class2
if strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation, 'Low')
    kuc = 1;
elseif strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation, 'High')
    kuc = 1.08;
else %midwing? something in between?
    kuc = 1.04;
end
mainGearMass = TorenbeekLGMass(kuc,MTOM,'main');
noseGearMass = TorenbeekLGMass(kuc,MTOM,'nose');

%% Add gears to Initiator object

obj.createLandingGear(MainGears,NoseGear,true);

AllGearParts = obj.Aircraft.findPart('LandingGear');
nMainGear = length(MainGears)*2; % times 2 for symmetry

wingGroup = struct();
for i = 1:length(AllGearParts)
    name = removeSpaces(AllGearParts{i}.Name);
    results.(name).CG = AllGearParts{i}.Position + [0 0 AllGearParts{i}.Length/3];
    switch AllGearParts{i}.Type
        case 'MainGear'
            results.(name).Mass = mainGearMass/nMainGear;
            
            % If placed on the wing, add to wing group
            if strcmpi(AllGearParts{i}.Location,'Main Wing')
                wingGroup.(name) = results.(name);
            end
        case 'NoseGear'
            results.(name).Mass = noseGearMass;
    end
end


end

    function mass =  TorenbeekLGMass(kuc,MTOM,type)
    MTOMlb = kg2lb(MTOM);
        switch type
            case 'nose'               
                A = 20;
                B = 0.10;
                C = 0;
                D = 2e-6;
            case 'main'
                A = 40;
                B = 0.16;
                C = 0.019;
                D = 1.5e-5;
            otherwise
                error('undefined landing gear type')
        end
        mass = lb2kg(kuc*(A + B*MTOMlb^0.75 + C*MTOMlb + D*MTOMlb^1.5));
    end

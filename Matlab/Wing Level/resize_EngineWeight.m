% (Re)-evalautes the engine weight for the engines in obj

function res = resize_EngineWeight(obj)


Engines = obj.Aircraft.findPart('Engine');
noEngines = length(Engines);

    for i=1:noEngines
        E = Engines{1,i};
        res{i} = getEngineWeight(obj,E,'Torenbeek');
    end

end
%% from getEngineWeight

function results = getEngineWeight(obj,Engine,Method)
%% Function Description
% This function computes the weights of the turbofans, turboprops, ducted
% fans. For the turbofan engines C2WE methods are used. For turboprops C2WE
% and component weight estimations can be used. For ducted fans only
% component weight estimations are used. 


%% New code
% Assumptions:
ElecMotorPowerDens = obj.Controller.getSetting('ElectroMotorPowerDensity')/1000/obj.Controller.getSetting('GTpowerDensity');           % Power density of an electric motor = 7.5 kW/kg standard with technology scenatio
ElecGenPowerDens = obj.Controller.getSetting('ElectroMotorPowerDensity')/1000/obj.Controller.getSetting('GTpowerDensity');              % Power density of an generator motor = 12 kW/kg standard with technology scenario
if obj.Controller.getSetting('GTpowerDensity') ~= 1 %to go to correct tech scenarios
    ElecMotorPowerDens = ElecMotorPowerDens - 2;
    ElecGenPowerDens = ElecGenPowerDens - 2;
end
KnacelleEM = 1*(1)*(1);             % 1.0 standard value (Knac) (em density factor i.e. ~ ElecGenPowerDens/12) 0.75 hs2/3
KnacelleGen = 0.75*(1)*(1);         % 0.75 standard value (Knac) (gen density factor) 0.375 hs2/3
KturbGen = 1;                       % turboshaft mass correction to regression through ref points: K = 0.7 ~= 6.5 kW/kg 0.41 10.5 hs2/3, 1 btf, 1 ref
                                    % nb turbo generator is turbo shaft,
                                    % sized based on turboprop engine data!
                                    % => hence increased powerdensity
                                    
% determine dry engine mass for the various engines
DatabaseHandle = obj.Controller.getModuleHandle('Database');
CG = Engine.Position + [Engine.Length/2 0 0]; %COG determination

switch Engine.Type
    case 'TurboFan'
        if isfield(obj.ModuleInput, 'engineMass')
            engineMass = obj.ModuleInput.engineMass;
            disp(['Using engine mass from input file: ' num2str(engineMass) ' kg']);
        else
            engineMass = obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
                'StaticThrust',Engine.Thrust/1000);
        end
        results.DryEngineMass.Mass = engineMass;
        results.DryEngineMass.CG = CG;
        switch Method
            case 'Torenbeek'
                results = TorenbeekTurbofan(obj,results,Engine,DatabaseHandle,CG,engineMass);
            case 'Raymer'
                results = RaymerTurbofan(obj,results,Engine,engineMass,CG);
            case 'GD'
        end
    case 'TurboProp'
        if isfield(obj.ModuleInput, 'engineMass')
            engineMass = obj.ModuleInput.engineMass;
            disp(['Using engine mass from input file: ' num2str(engineMass) ' kg']);
        else
            engineMass = obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
                'Power',Engine.Power/1000);
        end
        results.DryEngineMass.Mass = engineMass;
        results.DryEngineMass.CG = CG;
        switch Method
            case 'Torenbeek'
                results = TorenbeekTurboprop(obj,results,Engine,CG,engineMass);
        end
        if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
            if strcmpi(obj.Aircraft.ConfigurationParameters.HybridConfiguration,'PTE') || strcmpi(obj.Aircraft.ConfigurationParameters.HybridConfiguration,'parallel') 
                genID = arrayfun(@(p) strcmp(p.Type,'Generator'),Engine.Motor);
                results.GeneratorMass.Mass = (Engine.Motor(genID).Power/1000/ElecGenPowerDens);
                results.GeneratorMass.CG = Engine.Position + [0.2*Engine.Length 0 0];
            end
        end
    case 'TurboGen'
        turbineID = arrayfun(@(p) strcmp(p.Type,'Turbine'),Engine.Motor);
        engineMass = obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
            'Power',Engine.Motor(turbineID).Power/1000)*KturbGen;
        results.DryEngineMass.Mass = engineMass;
        results.DryEngineMass.CG = CG;
        genID = arrayfun(@(p) strcmp(p.Type,'Generator'),Engine.Motor);
        results.GeneratorMass.Mass = (Engine.Motor(genID).Power/1000/ElecGenPowerDens);
        results.GeneratorMass.CG = Engine.Position + [0.2*Engine.Length 0 0];
        switch Method
            case 'Torenbeek'
                results = TorenbeekTurbogen(results,Engine,CG,turbineID,genID,KnacelleGen,KturbGen,engineMass);
        end
    case 'BoostedTurboFan'
        turbineID = arrayfun(@(p) strcmp(p.Type,'Turbine'),Engine.Motor);
        turbineMass = obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
            'StaticThrust',Engine.Motor(turbineID).Thrust/1000);
        results.TurbineMotorMass.Mass = turbineMass;
        results.TurbineMotorMass.CG = CG;
        
        elecID = arrayfun(@(p) strcmp(p.Type,'Electric'),Engine.Motor);
        elecMass = (Engine.Motor(elecID).Power/1000)/ElecMotorPowerDens;
        results.electricMotorMass.Mass = elecMass;
        results.electricMotorMass.CG = CG;
        switch Method
            case 'Torenbeek'
                results = TorenbeekTurbofan(obj,results,Engine,DatabaseHandle,CG,turbineMass);
        end
        
    case {'ElectroProp','ElectroFan'}     
        engineMass = (Engine.Motor.Power/1000)/ElecMotorPowerDens;
        results.DryEngineMass.Mass = engineMass;
        results.DryEngineMass.CG = CG;
        switch Method
            case 'Torenbeek'
                results = TorenbeekElectro(results,Engine,CG,KnacelleEM);
        end
    case 'DuctedFan'
        engineMass = obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
            'Power',Engine.Power/1000);
        results.DryEngineMass.Mass = engineMass;
        results.DryEngineMass.CG = CG;
        if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
            if strcmpi(obj.Aircraft.ConfigurationParameters.HybridConfiguration,'PTE') || strcmpi(obj.Aircraft.ConfigurationParameters.HybridConfiguration,'parallel') 
                genID = arrayfun(@(p) strcmp(p.Type,'Generator'),Engine.Motor);
                results.GeneratorMass.Mass = (Engine.Motor(genID).Power/1000/ElecGenPowerDens);
                results.GeneratorMass.CG = Engine.Position + [0.2*Engine.Length 0 0];
            end
        end
        switch Method
            case 'Torenbeek'
                results = TorenbeekDuctedFan(obj,results,Engine,CG,engineMass);
        end
end

end % End of getEngineWeight.m

function results = TorenbeekTurbofan(obj,results,Engine,DatabaseHandle,CG,engineMass)
% Propulsion System Weight (ACCESSORY GEAR BOXES, AND DRIVES,
% POWERPLANT CONTROLS, STARTING AND IGNITION SYSTEM etc.)
% K_acousticliner = obj.Controller.getSetting('AcousticEngineLinerCorrection');
%FF_TO should be in lbs/s in Roskams book, part V, chapter 6
SFC_TO = DatabaseHandle.getReferenceEngine2('SFCDry','CruiseSFC',...
    obj.Aircraft.PerformanceParameters.SFC);                                % Specific fuel consumption take-off, SFC dry is approximately SFC TO
FF_TO = N2lbf(Engine.Thrust)*SFC_TO/3600;                                   % Fuel flow during take-off (lbs/s), engine thrust in N
Tto = N2lbf(Engine.Thrust);
% results.PropulsionSystem.Mass = lb2kg(36*FF_TO);    % Propulsion system weight (kg) (according to Roskam's definition of Torenbeeks method!)
oilSys = 0.02*engineMass;%kg
exhaust = 0.01*Tto;
drivesGearStarter = 0.03*(FF_TO)^1.168;
if Engine.ThrustReverser                                      % Take thrust reverser into account
    Wtr = 0.18*engineMass;
    Ktr = 1;
else
    Wtr = 0;
    Ktr = 0.9;          % reduction of 10% nacelle mass since no thrust reverser
end

results.PropulsionSystem.Mass = lb2kg(drivesGearStarter + exhaust) + oilSys + Wtr;
results.PropulsionSystem.CG = CG;                           % Propulsion system CG
% % Nacelle, includes the pylon weight
% if Engine.BypassRatio ~= 0 && Engine.Nacelle.Diameter > 1.5     % short or long nacelle (same cond. as in GeomEst.estimateEngines)
%     % short nacelle
%     results.Nacelle.Mass = lb2kg(0.065*Tto*Ktr);
% else
%     %long nacelle
%     results.Nacelle.Mass = lb2kg(0.055*Tto*Ktr);
% end
%detailed breakdown according to torenbeek for nacelle
engineMounts = 0.05*(engineMass);
Nacelle = Engine.Nacelle;
NacelleSwetft = 2*pi*m2ft(Nacelle.Outer*Nacelle.Length,2) + 2*pi*m2ft(Nacelle.Inner*Nacelle.Length,2);
DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor');
CruiseAirspeed  =   obj.Aircraft.Requirements.CruiseSpeed;
VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
%nacelle structure, pylon & struts, cowling, flaps and raffles
nacelleStructure= lb2kg(0.03*sqrt(VD)*NacelleSwetft^1.3);
%gas generator cowling and plug
gasGenCowling = lb2kg(3*NacelleSwetft);
%sound suppression; over half the nacelle length, taking the average area
%between inside and outside
noiseSupp = lb2kg(0.35*0.5*NacelleSwetft/2);
SplitterArea = 0;%assume not present?
splitterPlates = lb2kg(1.75*SplitterArea); 
fireWallArea = 0; %assume not present?
fireWalls = lb2kg(1.13*fireWallArea);

results.Nacelle.Mass = engineMounts + nacelleStructure + gasGenCowling + noiseSupp + splitterPlates + fireWalls;
results.Nacelle.CG = CG;

end

function results = TorenbeekTurboprop(obj,results,Engine,CG,engineMass)
% Propulsion System Weight (ACCESSORY GEAR BOXES, AND DRIVES,
% POWERPLANT CONTROLS, STARTING AND IGNITION SYSTEM)
Pto = W2hp(Engine.Power);
%oil system and cooler:
oilSys = 0.07*engineMass;%kg
results.PropulsionSystem.Mass = lb2kg((0.4*Pto^0.8)*1.3)+oilSys;    % Propulsion system weight 30% extra for variable pitch (kg)
results.PropulsionSystem.CG = CG;                           % Propulsion system CG

AllGearParts = obj.Aircraft.findPart('LandingGear');

%default to 0
nacelleGear = 0;
for i = 1:length(AllGearParts)
    if (strcmpi(AllGearParts{i}.Type,'MainGear'))
       % If placed on the wing, set flag to true for nacellegear
       % else, gear on fuselage, not folding into engine nacelle
       if strcmpi(AllGearParts{i}.Location,'Main Wing')
           nacelleGear = 1;
           %break loop, not necessary to continue anymore
           break;
       end      
    end
end

kNacGear = nacelleGear*0.04;
% simplified method
results.Nacelle.Mass = lb2kg((0.14+kNacGear)*Pto);

% E.Torebeek - Synthesis of Subsonic Airplane Design; p.284 at the right
% bottom in the text Wn = 0.14Pto - Total nacelle mass. 
% However, we estimate the pylon and ducts, so we have to deduct those (as given per Torenbeek)
% to get the real CB weight. See expressions in Table 8-8 on p.284
% TotalNacelle = lb2kg((0.14)*Pto);%this is the default centerbody mass for a turboprop. Duct should be added

DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor');
CruiseAirspeed  =   obj.Aircraft.Requirements.CruiseSpeed;
VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
centerBody = Engine.Centerbody;
centerBodyft = 2*pi*m2ft(centerBody.Outer*centerBody.Length,2);
%nacelle structure, pylon & struts, cowling, flaps and raffles
nacelleStructure= lb2kg(0.03*sqrt(VD)*centerBodyft^1.3);
%detailed breakdown according to torenbeek for nacelle


%gas generator cowling and plug
gasGenCowling = lb2kg(3*centerBodyft);
%sound suppression; over half the centerbody length, taking the average area
%between inside and outside
noiseSupp = lb2kg(0.35*0.5*centerBodyft/2);
SplitterArea = 0;%assume not present?
splitterPlates = lb2kg(1.75*SplitterArea); 
fireWallArea = 0; %assume not present?
fireWalls = lb2kg(1.13*fireWallArea);

%Propeller Installation Updated torenbeek book!
%number of propellers, in this case per engine, since calculation is done
%per engine
%Np = length(Engine.Fan); %number of prop
Bp = Engine.Fan.NoBlades; %number of blades per prop
Dp = m2ft(Engine.FanDiameter,1) ; %propeller diameter in feet (Pto in bhp)
%results.Propeller.Mass = lb2kg(0.108*(Dp*Pto*sqrt(Bp))^0.78174);
%modified regression based on TCDS data form EASA, FAA and CAA
%=CONVERT(0.108*(CONVERT(F7;"m";"ft"))^0.85*(SQRT(D7))^0.85*(CONVERT(G7;"kW";"HP"))^0.67;"lbm";"kg")
results.Propeller.Mass = lb2kg(0.108*(Dp^0.85)*(sqrt(Bp)^0.85)*(Pto^0.67));
results.Propeller.CG = Engine.Position;

%add prop installation to engine mount according to table 8.8
engineMounts = 0.05*(engineMass + results.Propeller.Mass);
total_Nacelle_Mass = engineMounts + nacelleStructure + gasGenCowling + noiseSupp + splitterPlates + fireWalls;
results.Nacelle.Mass = lb2kg((kNacGear)*Pto) + total_Nacelle_Mass;
results.Nacelle.CG = CG;
end

function results = TorenbeekDuctedFan(obj,results,Engine,CG,engineMass)
% Propulsion System Weight
Pto = W2hp(Engine.Power);
oilSys = 0.07*engineMass; %kg
results.PropulsionSystem.Mass = lb2kg((0.4*Pto^0.8)*1.3 )+ oilSys;    % Propulsion system weight 30% extra for variable pitch (kg); same as turboprop
results.PropulsionSystem.CG = CG;                           % Propulsion system CG

% ----------------- Did not work ------------------------------------------
% E.Torebeek - Synthesis of Subsonic Airplane Design; p.284 at the right
% bottom in the text Wn = 0.14Pto - Total nacelle mass. 
% However, we estimate the pylon and ducts, so we have to deduct those (as given per Torenbeek)
% to get the real CB weight. See expressions in Table 8-8 on p.284
% TotalNacelle = lb2kg((0.14)*Pto);%this is the default centerbody mass for a turboprop. Duct should be added

DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor');
CruiseAirspeed  =   obj.Aircraft.Requirements.CruiseSpeed;
VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
centerBody = Engine.Centerbody;
centerBodyft = 2*pi*m2ft(centerBody.Outer*centerBody.Length,2);
%nacelle structure, pylon & struts, cowling, flaps and raffles
% nacelleStructure= lb2kg(0.03*sqrt(VD)*DuctSwetft^1.3);
nacelleStructure = 0; %this is what we calculate separately for DUUC type engine
%detailed breakdown according to torenbeek for nacelle

engineMounts = 0.05*(engineMass);

%gas generator cowling and plug
gasGenCowling = lb2kg(3*centerBodyft);
%sound suppression; over half the nacelle length, taking the average area
%between inside and outside
noiseSupp = lb2kg(0.35*0.5*centerBodyft/2);
SplitterArea = 0;%assume not present?
splitterPlates = lb2kg(1.75*SplitterArea); 
fireWallArea = 0; %assume not present?
fireWalls = lb2kg(1.13*fireWallArea);

total_Nacelle_Mass = engineMounts + nacelleStructure + gasGenCowling + noiseSupp + splitterPlates + fireWalls;



% -------------------------------------------------------------------------

% Subtraction did not work 
centerbody = lb2kg((0.14)*Pto) ;%this is the default centerbody mass for a turboprop. Duct should be added
centerbody = total_Nacelle_Mass;
% But is this needed at all? Isn't it just the dry engine mass?? 
% centerbody = 0;

results.Nacelle.CG = CG;

%%duct based on raymer nacelle sizing
%Nacelle
Nlt = m2ft(Engine.Nacelle.Length);
Nw = m2ft(Engine.Diameter);
Nz = obj.Controller.getSetting('MaxLoadFactor') * ...           % Ultimate load factor (-)
            obj.Controller.getSetting('SafetyFactor');
if ~isempty(Engine.Pylon)
    Kng = 1.017;
else
    Kng = 1;
end
EngineParts = obj.Aircraft.findPart('Engine');
totNen = length(EngineParts);      %this should be only for number of ducted fans!
ductedfans = cell(1,totNen);
for ind=1:totNen
    ductedfans{ind} = double(arrayfun(@(p) strcmp(p.Type,'DuctedFan'),EngineParts{ind}));
end
Nen = sum(cell2mat(ductedfans));
Wec = kg2lb(engineMass);               % Weight of engine and contents (lbs)
Sn = m2ft(Engine.Nacelle.surfaceArea('outer'),2);                        % Nacelle Wetted area (ft^2)
Spylon = m2ft(Engine.Pylon.Area,2);
% % Old method 
% -----------------------------------------------------------------------------------------------
% DuctMass = lb2kg(0.6724*Kng*Nlt^0.1 * Nw^0.294 * ... % Nacelle mass (kg)
%     Nz^0.119 * Wec^0.611 * Nen^0.984 *  ...
%     Sn^0.224)/Nen;
% 
% %assumed duct to be 60% of turbofan nacelle mass, since centerbody already
% %included
% %torenbeek horizontal tail mass
% DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor');
% %Global variables
% Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
% CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
% CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
% VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
% Kuht = 1.143;           % All moving tail: 1.143
% Kcomp = 1;  %composite correctionfactor
% PylonMass = lb2kg(Kcomp*Kuht*Spylon*(3.81*( (Spylon^0.2*VD)/(1000*cosd(0)^0.5) )-0.287));
% results.Nacelle.Mass = centerbody + DuctMass + PylonMass;
% -----------------------------------------------------------------------------------------------
% % With FEM results taken from Class 2.5. This is necessary because otherwise
% % Class 2 and Class 2.5 do not converge. 
% % Firstly, the pylon is sized as a horizontal tail
if isfield(obj.Controller.Results,'FemPylonWeight') && ...
        isfield(obj.Controller.Results.FemPylonWeight,'DUUCPylon') && isfield(obj.Controller.Results.FemPylonWeight.DUUCPylon,'Mass')
    PylonRes = obj.Controller.getModuleResults('FemPylonWeight');
    PylonMass = PylonRes.DUUCPylon.Mass;
else
%     Torenbeek horizontal tail mass
%     DiveSpeedFactor = obj.Controller.getSetting('DiveMachFactor');
%     Global variables
%     Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
%     CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
%     CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
%     VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
    Kuht = 1.143;           % All moving tail: 1.143
    Kcomp = 1;  %composite correctionfactor
    PylonMass = lb2kg(Kcomp*Kuht*Spylon*(3.81*( (Spylon^0.2*VD)/(1000*cosd(0)^0.5) )-0.287));
end

if isfield(obj.Controller.Results,'FemDuctWeight') && isfield(obj.Controller.Results.FemDuctWeight,'Mass')
    DuctRes = obj.Controller.getModuleResults('FemDuctWeight');
    DuctMass = DuctRes.Mass.Total;
    results.Nacelle.Mass = centerbody + DuctMass + PylonMass;
else 
    %     Nacelle mass (kg)
    DuctMass = lb2kg(0.6724*Kng*Nlt^0.1 * Nw^0.294 * Nz^0.119 * Wec^0.611 * Nen^0.984 * Sn^0.224)/Nen;
    results.Nacelle.Mass = centerbody + DuctMass + PylonMass;
end

% results.Nacelle.Mass = centerbody + DuctMass + PylonMass;

results.Nacelle.BDNacelleWeights = struct;
% results.Nacelle.BDNacelleWeights.CB = centerbody;
results.Nacelle.BDNacelleWeights.CB = centerbody;
results.Nacelle.BDNacelleWeights.duct = DuctMass;
results.Nacelle.BDNacelleWeights.pylon = PylonMass;
% obj.Controller.runModule('FemPylonWeight');
% PylonRes = obj.Controller.getModuleResults('FemPylonWeight');
% PylonMass = PylonRes.DUUCPylon.Mass;

% results.Nacelle.Mass = centerbody + 0.6*ductmass + pylonmass;
% results.Nacelle.Mass = centerbody + DuctMass + PylonMass;
% results.Nacelle.BDNacelleWeights = struct;
% results.Nacelle.BDNacelleWeights.CB = centerbody;
% results.Nacelle.BDNacelleWeights.duct = 0.6*ductmass;
% results.Nacelle.BDNacelleWeights.pylon = pylonmass;

%Propeller Installation Updated torenbeek book!
%number of propellers, in this case per engine, since calculation is done
%per engine
% Np = length(Engine.Fan); %number of prop
% Bp = Engine.Fan.NoBlades; %number of blades per prop
% Dp = m2ft(Engine.FanDiameter,1) ; %propeller diameter in feet (Pto in bhp)
% results.Propeller.Mass = lb2kg(0.108*Np*(Dp*Pto*sqrt(Bp))^0.78174);
%Propeller Installation Updated torenbeek book!
%number of propellers, in this case per engine, since calculation is done
%per engine
%Np = length(Engine.Fan); %number of prop
Bp = Engine.Fan.NoBlades; %number of blades per prop
Dp = m2ft(Engine.FanDiameter,1) ; %propeller diameter in feet (Pto in bhp)
%results.Propeller.Mass = lb2kg(0.108*(Dp*Pto*sqrt(Bp))^0.78174);
%modified regression based on TCDS data form EASA, FAA and CAA
%=CONVERT(0.108*(CONVERT(F7;"m";"ft"))^0.85*(SQRT(D7))^0.85*(CONVERT(G7;"kW";"HP"))^0.67;"lbm";"kg")
results.Propeller.Mass = lb2kg(0.108*(Dp^0.85)*(sqrt(Bp)^0.85)*(Pto^0.67));
results.Propeller.CG = Engine.Position;
end

function results = RaymerTurbofan(obj,results,Engine,engineMass,CG)
EngineParts = obj.Aircraft.findPart('Engine');
totNen = length(EngineParts);      %this should be only for number of ducted fans!
turbofans = cell(1,noEngines);
for ind=1:totNen
    turbofans{ind} = double(arrayfun(@(p) strcmp(p.Type,'TurboFan'),EngineParts{ind}));
end
Nen = sum(cell2mat(turbofans));
Lec = sum(abs(Engine.Position));
%Engine Controls
results.Enginecontrols.Mass = lb2kg(5 + 0.8*Lec);        % Engine controls weight (kg)
results.Enginecontrols.CG = CG;                                     % Engine controls CG
% Starter
results.Starter.Mass = lb2kg(49.19*(Nen*kg2lb(engineMass)/1000)^0.541)/Nen;
results.Starter.CG = CG;                                            % Starter CG
%Nacelle
Nlt = m2ft(Engine.Nacelle.Length);
Nw = m2ft(Engine.Diameter);
Nz = obj.Controller.getSetting('MaxLoadFactor') * ...           % Ultimate load factor (-)
            obj.Controller.getSetting('SafetyFactor');
Kp = 1;  %turbofan engine
if ~isempty(Engine.Pylon)
    Kng = 1.017;
else
    keyboard
    Kng = 1;
end
if Engine.ThrustReverser                                         % Correction factor for thrust reverser
    Ktr = 1.18;
else
    Ktr = 1;
end
Wec = 2.331*kg2lb(engineMass)^0.901 * Kp * Ktr;                  % Weight of engine and contents (lbs)
Sn = m2ft(Engine.surfaceArea('outer'),2);                        % Nacelle Wetted area (ft^2)
results.Nacelle.Mass = lb2kg(0.6724*Kng*Nlt^0.1 * Nw^0.294 * ... % Nacelle mass (kg)
    Nz^0.119 * Wec^0.611 * Nen^0.984 *  ...
    Sn^0.224)/Nen;
results.Nacelle.CG = CG;

end

function results = TorenbeekTurbogen(results,Engine,CG,turbineID,genID,KnacelleGen,KturbGen,engineMass)
% Propulsion System Weight
Pturb = W2hp(Engine.Motor(turbineID).Power);
oilSys = 0.07*engineMass;%kg
results.PropulsionSystem.Mass = lb2kg((0.4*Pturb^0.8))+oilSys;     % Propulsion system weight same as basic TurboProp core
results.PropulsionSystem.CG = CG;                           % Propulsion system CG
kNacGear = 0;                                               % TurboGenerators can not have gear mounted in nacelle - Design choice - M. Brown
turbMass = results.DryEngineMass.Mass;
genMass = results.GeneratorMass.Mass;

results.Nacelle.Mass = lb2kg((0.14+kNacGear)*Pturb)*(KturbGen+KnacelleGen*genMass/turbMass);
results.Nacelle.CG = CG;
end

function results = TorenbeekElectro(results,Engine,CG,KnacelleEM)
% Propulsion System Weight
Pto = W2hp(Engine.Motor.Power);
results.Nacelle.Mass = lb2kg(0.10*KnacelleEM*Pto);
results.Nacelle.CG = CG;

%Propeller Installation Updated torenbeek book!
%number of propellers, in this case per engine, since calculation is done
%per engine
% Np = length(Engine.Fan); %number of prop
Bp = Engine.Fan.NoBlades; %number of blades per prop
Dp = m2ft(Engine.FanDiameter,1) ; %propeller diameter in feet (Pto in bhp)
%results.Propeller.Mass = lb2kg(0.108*(Dp*Pto*sqrt(Bp))^0.78174);
%modified regression based on TCDS data form EASA, FAA and CAA
%=CONVERT(0.108*(CONVERT(F7;"m";"ft"))^0.85*(SQRT(D7))^0.85*(CONVERT(G7;"kW";"HP"))^0.67;"lbm";"kg")
results.Propeller.Mass = lb2kg(0.108*(Dp^0.85)*(sqrt(Bp)^0.85)*(Pto^0.67));
results.Propeller.CG = Engine.Position;
end



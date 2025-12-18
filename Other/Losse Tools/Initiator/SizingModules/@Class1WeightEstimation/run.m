function run(obj)
% RUN Class I Weight Estimation
% Class 1 Weight Estimation is performed for a number of missions (with different Payload/Range/Altitude/Speed requirements). 
% OEM is determined from reference data
% Mission fuel and TOM is determined in the missionEstimate function for each mission.
% MTOM is then determined and the critical harmonic mission is determined
% Harmonic mission range is then determined for max payload and MTOM

% Original script: Arne Slingerland (2013)
% Major updates  : Malcom Brown (2015)

%% Get Input (same for all missions)
defaultMissionNo = obj.Aircraft.MissionRequirements.DefaultMissionNo;

% H/g; H = calorific value of fuel
H_g  = obj.Controller.getSetting('FuelHg') * 1000;

% SFC Input
if isfield(obj.Aircraft.PerformanceParameters,'SFC')
    cruiseSFC = obj.Aircraft.PerformanceParameters.SFC;
    loiterSFC = cruiseSFC;
elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
    cruiseBSFC = obj.Aircraft.PerformanceParameters.BSFC;
    loiterBSFC = 1.5*cruiseBSFC;
else
    error('Please specify SFC');
end

Engines = obj.Aircraft.findPart('Engine',true);
engineType = Engines{1}.Type;

% For Turboprop Engines determine Prop Efficiency
if strcmpi(engineType,'TurboProp') || strcmpi(engineType, 'DuctedFan')
    if isfield(obj.Aircraft.PerformanceParameters,'CruisePropEfficiency')
        obj.missionConstants.CruisepropEff = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
    else
        error('Please specify CruisePropEfficiency')
    end
end
 
if isfield(obj.Aircraft.PerformanceParameters,'LDmax')   
    LDmax = obj.Aircraft.PerformanceParameters.LDmax;   
    switch engineType                       % Based on Raymer (section 3.4)
        case {'TurboProp','DuctedFan','ElectroProp'}
            cruiseLD = LDmax;
            loiterLD = 0.866 * LDmax;         
        case {'TurboFan','BoostedTurboFan'}
            cruiseLD = 0.866 * LDmax;       % Constant altitude cruise
%            cruiseLD = 0.943 * LDmax;      % Climb cruise (Nicolai)
            loiterLD = LDmax;
    end
else
    error('Please specify LDmax')
end
obj.Aircraft.PerformanceParameters.CruiseLD = cruiseLD;
obj.Aircraft.PerformanceParameters.LoiterLD = loiterLD;

% Fuel fractions
FFStartUp = obj.Controller.getSetting('FFStartUp');
FFTaxi = obj.Controller.getSetting('FFTaxi');

% Flight Conditions (from default mission)
if isfield(obj.Aircraft.MissionRequirements.Mission{defaultMissionNo},'DivRange')
    divRange = obj.Aircraft.MissionRequirements.Mission{defaultMissionNo}.DivRange * 1000;
else
    divRange = 0;
end

if isfield(obj.Aircraft.MissionRequirements.Mission{defaultMissionNo}, 'LoiterTime')
    LoiterTime = obj.Aircraft.MissionRequirements.Mission{defaultMissionNo}.LoiterTime * 60;
else
    LoiterTime = 0;
end

% Reserve fuel fraction
if isfield(obj.Aircraft.MissionRequirements.Mission{defaultMissionNo},'resFuelFrac')
    resFuelFrac = obj.Aircraft.MissionRequirements.Mission{defaultMissionNo}.resFuelFrac;
else
    resFuelFrac = 0;
end

% Extended flight time
if isfield(obj.Aircraft.MissionRequirements.Mission{defaultMissionNo},'ExtensionTime')
    ExtensionTime = obj.Aircraft.MissionRequirements.Mission{defaultMissionNo}.ExtensionTime * 60;
else
    ExtensionTime = 0;
end

% Write variables to structure for use in missionEstimation
obj.missionConstants.seaATM     = Atmosphere(0);
obj.missionConstants.H_g        = H_g;
if isfield(obj.Aircraft.PerformanceParameters,'SFC')
    obj.missionConstants.loiterSFC  = loiterSFC;
    obj.missionConstants.cruiseSFC  = cruiseSFC;
elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
    obj.missionConstants.loiterBSFC  = loiterBSFC;
    obj.missionConstants.cruiseBSFC  = cruiseBSFC;
end
obj.missionConstants.engineType = engineType;
obj.missionConstants.cruiseLD   = cruiseLD;
obj.missionConstants.loiterLD   = loiterLD;
obj.missionConstants.FFStartUp  = FFStartUp;
obj.missionConstants.FFTaxi     = FFTaxi;
obj.missionConstants.divRange   = divRange;
obj.missionConstants.LoiterTime = LoiterTime;
obj.missionConstants.resFuelFrac   = resFuelFrac;
obj.missionConstants.ExtensionTime = ExtensionTime;
obj.missionConstants.MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');

%% Get mission payload requirements
missionCount = length(obj.Aircraft.MissionRequirements.Mission);
MassPerPax = obj.Controller.getSetting('PaxMass');
LuggageMassPerPax = obj.Controller.getSetting('LuggageMass');

for i = 1:missionCount
    if isfield(obj.Aircraft.MissionRequirements.Mission{i},'Pax')
        NoPax(i) = obj.Aircraft.MissionRequirements.Mission{i}.Pax;
    else
        NoPax(i) = 0;
    end
end
MaxPax = max(NoPax);
obj.Aircraft.Requirements.MaxPax = MaxPax;
if ~isfield(obj.Aircraft.Requirements,'MaxPaxInitial')
    obj.Aircraft.Requirements.MaxPaxInitial = MaxPax;
end

for i = 1:missionCount
    MissionName = removeSpaces(obj.Aircraft.MissionRequirements.Mission{i}.Name);
    
    PaxMass = 0;
    CargoMass = 0;
    LuggageMass = 0;
    PayloadMass = 0;
    
    PaxCase = false;
    CargoCase = false;
    PayloadCase = false;
    
    if isfield(obj.MissionCases, MissionName)
        PaxCase = obj.MissionCases.(MissionName).PaxCase;
        CargoCase = obj.MissionCases.(MissionName).CargoCase;
        PayloadCase = obj.MissionCases.(MissionName).PayloadCase;
        if PaxCase
            PaxMass = obj.Aircraft.MissionRequirements.Mission{i}.Pax*MassPerPax;
            LuggageMass = obj.Aircraft.MissionRequirements.Mission{i}.Pax*LuggageMassPerPax;
        end
        if CargoCase
            CargoMass = obj.Aircraft.MissionRequirements.Mission{i}.CargoMass;
        end
        if PayloadCase
            PayloadMass = obj.Aircraft.MissionRequirements.Mission{i}.PayloadMass;
        end
    else
        % check if payload, pax and cargo requirements are input
        if isfield(obj.Aircraft.MissionRequirements.Mission{i},'Pax')
            PaxCase = true;
            PaxMass = obj.Aircraft.MissionRequirements.Mission{i}.Pax*MassPerPax;
            LuggageMass = obj.Aircraft.MissionRequirements.Mission{i}.Pax*LuggageMassPerPax;
        end
        
        if isfield(obj.Aircraft.MissionRequirements.Mission{i},'Cargo')
            CargoCase = true;
            CargoMass = obj.Aircraft.MissionRequirements.Mission{i}.CargoMass;
        end
        
        if isfield(obj.Aircraft.MissionRequirements.Mission{i},'PayloadMass')
            PayloadCase = true;
            PayloadMass = obj.Aircraft.MissionRequirements.Mission{i}.PayloadMass;
        end
        
        obj.MissionCases.(MissionName).PaxCase = PaxCase;
        obj.MissionCases.(MissionName).CargoCase = CargoCase;
        obj.MissionCases.(MissionName).PayloadCase = PayloadCase;
    end   
    
    
    % determine the correct division of payload over pax and cargo
    if PayloadCase
        if PaxCase && CargoCase
            CargoMass = CargoMass + LuggageMass;
            if CargoMass + PaxMass ~= PayloadMass
                error('Payload, passenger and cargo requirements do not match for %s', MissionName')
            end
        elseif PaxCase
            CargoMass = PayloadMass - PaxMass;
            if CargoMass < LuggageMass 
                error('Not enough payload for passengers and luggage for mission %s',MissionName)
            end
        else
            PaxFull = round(PayloadMass/(MassPerPax+LuggageMassPerPax));
            RemPax = MaxPax-PaxFull;
            if RemPax < 0 
                PaxFull = MaxPax;
                PaxMass = PaxFull*MassPerPax;
                CargoMass = PayloadMass-PaxMass;
            else
                CargoMass = PaxFull*LuggageMassPerPax;
            end
        end
    elseif PaxCase && CargoCase
        CargoMass = CargoMass + LuggageMass;
        PayloadMass = PaxMass + CargoMass;
    elseif PaxCase
        CargoMass = LuggageMass;
        PayloadMass = PaxMass + CargoMass;
    elseif CargoCase
        PayloadMass = CargoMass;
    else
        error('Please specify PayloadMass OR Pax and/or CargoMass for %s', MissionName)
    end
    obj.Aircraft.MissionRequirements.Mission{i}.PayloadMass = PayloadMass;
    obj.Aircraft.MissionRequirements.Mission{i}.PaxMass = PaxMass;
    obj.Aircraft.MissionRequirements.Mission{i}.CargoMass = CargoMass;
    allCargo(i) = CargoMass;
    missionPLM(i) = PayloadMass;
    range(i) = obj.Aircraft.MissionRequirements.Mission{i}.Range;
end

obj.Aircraft.Requirements.MaxCargoMass = max(allCargo);

%% Estimate OEM for harmonic mission from reference aircraft database

% Get data from reference aircraft
DatabaseHandle = obj.Controller.getModuleHandle('Database');
dbOEM   = DatabaseHandle.getReferenceAircraft('OEM');
dbPLM   = DatabaseHandle.getReferenceAircraft('PayloadMass');

% determine max payload mass and for which mission it occurs
[maxPLM, maxPLMindex]= max(missionPLM);

if isfield(obj.ModuleInput,'WeightResults')
    OEM = obj.ModuleInput.WeightResults.OEM;
else
    if strcmpi(obj.Aircraft.Type,'Bizjet')
        % linear fit between ref AC sqrt(payload*range) and OEM
        dbRange = DatabaseHandle.getReferenceAircraft('Range');
        PolyOEM = polyfit(sqrt(dbPLM.*dbRange),dbOEM,1);
        % OEM determined from OEM fit
        maxPLMrange = range(maxPLMindex);
        OEM = polyval(PolyOEM,sqrt(maxPLM*maxPLMrange));
    else
        % linear fit between ref AC payload and OEM
        PolyOEM = polyfit(dbPLM,dbOEM,1);
        % OEM determined from OEM fit
        OEM = polyval(PolyOEM,maxPLM);
    end
    % Correct OEM for any structures made out of composite: see Roskam I table
    % 2.16 It is assumed that fuselage and wing are 25% of EOM (see Torenbeek 
    % Fig 42.25) 
    if any(obj.Aircraft.ConfigurationParameters.CompositeStructures)
        Correction = obj.Aircraft.ConfigurationParameters.CompositeStructures.*...
            obj.Controller.getSetting('CompositeCorrection');
        OEMContribution = [0.25 0.25 0.03];
        PartWeight = zeros(1,3);
        for n=1:3
            if Correction(n) > 0
                PartWeight(n) = Correction(n)*OEMContribution(n)*OEM;
            else
                PartWeight(n) = OEMContribution(n)*OEM;
            end    
        end
        OEM = (1-sum(OEMContribution))*OEM + sum(PartWeight);
    end  
end



% Write the OEM to the results struct (only OEM save location)
obj.Results.OEM = OEM;

%% Calculate the takeoff mass of the AC for each mission using the OEM and fuel fractions
for i=1:missionCount
    obj.missionEstimation(i,OEM);  
    
    MissionNames{i,1} = removeSpaces(obj.Aircraft.MissionRequirements.Mission{i}.Name);
    missionTOM(i) = obj.MissRes.(MissionNames{i,1}).TOM;
    missionZFM(i) = obj.MissRes.(MissionNames{i,1}).ZFM;
    missionFF(i)   = obj.MissRes.(MissionNames{i,1}).FFTotal;
    missionFF_miss(i)= obj.MissRes.(MissionNames{i,1}).FFMission;
    missionResFF(i) = obj.MissRes.(MissionNames{i,1}).FFRes;
    missionResFF_miss(i) = obj.MissRes.(MissionNames{i,1}).resFF_missionFuel;
end

% fuel mass for all the missions
missionFM  = missionTOM .* missionFF;


%% Analyse the found mission TOM to determine the harmonic mission

% if there is only one mission it is automatically harmonic
if missionCount > 1  
    % Find maximum TOM from those calculated for each mission:
    [MTOM, ~] = max(missionTOM);

    % use reserve fuel from MaxPL mission since it will have the lowest overall fuel fraction
    ResFuelMass = missionResFF(maxPLMindex)*missionZFM(maxPLMindex);

    % TOM at max payload
    TOM_MPL = (maxPLM + OEM) / (1 - missionFF(maxPLMindex));
    
    % Check that MTOM coincides with the TOM of the max payload mission
    if MTOM ~= TOM_MPL
        % if it does not it will size harmonic mission range since more fuel could be fitted at max payload
        obj.showMessage('Secondary mission critical, changing harmonic range')
        HarmRange = HarmonicRange(obj,MTOM,OEM,maxPLM,maxPLMindex,ResFuelMass);
        obj.Aircraft.MissionRequirements.HarmSameInputMission = 'none';
    else
        % if it does, harmonic range is the same as that of the max payload mission
        HarmRange =  obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Range;
        obj.Aircraft.MissionRequirements.HarmSameInputMission = obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Name;
    end
    
    % Write harmonic mission results
    obj.Results.HarmonicMission.MTOM = MTOM;
    obj.Results.HarmonicMission.PLM  = maxPLM;
    obj.Results.HarmonicMission.FM   = MTOM-OEM-maxPLM;
    ZFM = OEM+maxPLM;
    obj.Results.HarmonicMission.ZFM  = ZFM;
    obj.Results.HarmonicMission.MRM  = MTOM / (FFStartUp * FFTaxi);
    obj.Results.HarmonicMission.DLM  = OEM+maxPLM+ResFuelMass;
    if isnan(obj.missionConstants.MLMratio)
        obj.Results.HarmonicMission.MLM  = (0.2 + 0.9 * exp(-HarmRange /1854)) * (MTOM - ZFM) + ZFM;   % Torenbeek, p.275
    else
        obj.Results.HarmonicMission.MLM = obj.missionConstants.MLMratio*MTOM;
    end    
    obj.Results.HarmonicMission.FFTotal     = (MTOM-OEM-maxPLM)/MTOM;        % Wf_total / W_to
    obj.Results.HarmonicMission.FFMission   = (MTOM-OEM-maxPLM-ResFuelMass)/MTOM;      % Wf_mission / W_to
    obj.Results.HarmonicMission.FFReserve   = ResFuelMass/ZFM;          % Wf_res / W_zeroFuel
    
    % Set Harmonic mission requirements
    obj.Aircraft.Requirements.Range = HarmRange;
    obj.Aircraft.Requirements.PayloadMass = maxPLM;
    
    missReq = obj.Aircraft.MissionRequirements.Mission{maxPLMindex};
    obj.Aircraft.Requirements.CargoMass = missReq.CargoMass;
    obj.Aircraft.Requirements.PaxMass = missReq.PaxMass;
    obj.Aircraft.Requirements.Pax = missReq.Pax;
    obj.Aircraft.Requirements.CruiseMach = missReq.CruiseMach;
    obj.Aircraft.Requirements.CruiseSpeed = missReq.CruiseSpeed;
    obj.Aircraft.Requirements.Altitude = missReq.Altitude;
    
    % Write input mission results
    for i = 1:missionCount
        obj.Results.InputMissions{i}.MissionName = obj.Aircraft.MissionRequirements.Mission{i}.Name;
        obj.Results.InputMissions{i}.TOM = missionTOM(i);
        obj.Results.InputMissions{i}.PLM  = missionPLM(i);
        obj.Results.InputMissions{i}.FM   = missionFM(i);
        obj.Results.InputMissions{i}.ZFM  = OEM+missionPLM(i);
        obj.Results.InputMissions{i}.MRM  = missionTOM(i) / (FFStartUp * FFTaxi);
    
        obj.Results.InputMissions{i}.FFTotal = missionFF(i);
        obj.Results.InputMissions{i}.FFMission = missionFF_miss(i);
        obj.Results.InputMissions{i}.FFReserve = missionResFF(i);
    end
    
else
    % Only one mission so it is automatically harmonic
    if isfield(obj.Aircraft.Requirements,'MaxPaxInitial')
        MaxPaxInitial = obj.Aircraft.Requirements.MaxPaxInitial;
    else
        MaxPaxInitial = obj.Aircraft.MissionRequirements.Mission{1,1}.Pax;
    end
    obj.Aircraft.Requirements = obj.Aircraft.MissionRequirements.Mission{1,1};
    obj.Aircraft.Requirements.MaxPax = obj.Aircraft.MissionRequirements.Mission{1,1}.Pax;
    obj.Aircraft.Requirements.MaxPaxInitial = MaxPaxInitial;
    
    obj.Aircraft.MissionRequirements.HarmSameInputMission = obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Name;

    HarmRange = obj.Aircraft.Requirements.Range;
    
    obj.Results.HarmonicMission.MTOM = missionTOM;
    obj.Results.HarmonicMission.PLM  = missionPLM;
    obj.Results.HarmonicMission.FM   = missionFM;
    ZFM = OEM+missionPLM;
    obj.Results.HarmonicMission.ZFM  = ZFM;
    obj.Results.HarmonicMission.MRM  = missionTOM / (FFStartUp * FFTaxi);
    obj.Results.HarmonicMission.DLM  = missionTOM*(1 - missionFF_miss);
    if isnan(obj.missionConstants.MLMratio)
        obj.Results.HarmonicMission.MLM  = (0.2 + 0.9 * exp(-HarmRange /1854)) * (missionTOM - ZFM) + ZFM;   % Torenbeek, p.275
    else
        obj.Results.HarmonicMission.MLM = obj.missionConstants.MLMratio*missionTOM;
    end        
    obj.Results.HarmonicMission.FFTotal     = missionFF;        % Wf_total / W_to
    obj.Results.HarmonicMission.FFMission   = missionFF_miss;    % Wf_mission / W_to
    obj.Results.HarmonicMission.FFReserve   = missionResFF;     % Wf_res / W_zeroFuel
    
    obj.Results.InputMissions{1}.MissionName = obj.Aircraft.MissionRequirements.Mission{1}.Name;
    obj.Results.InputMissions{1}.TOM = missionTOM;
    obj.Results.InputMissions{1}.PLM  = missionPLM;
    obj.Results.InputMissions{1}.FM   = missionFM;
    obj.Results.InputMissions{1}.ZFM  = ZFM;
    obj.Results.InputMissions{1}.MRM  = missionTOM / (FFStartUp * FFTaxi);
    
    obj.Results.InputMissions{1}.FFTotal = missionFF;
    obj.Results.InputMissions{1}.FFMission = missionFF_miss;
    obj.Results.InputMissions{1}.FFReserve = missionResFF;
    MTOM = missionTOM;
end

%% plotting class 1 payload range diagram

Class1PayloadRange = obj.Controller.getFigure(10);
set(Class1PayloadRange,'Name','Class 1 Payload-Range diagram')
clf
hold on
plot(obj.Aircraft.Requirements.Range,OEM/1e3,'ro')
plot(obj.Aircraft.Requirements.Range,(OEM+obj.Results.HarmonicMission.PLM)/1e3,'rs')
h1 = plot(obj.Aircraft.Requirements.Range,obj.Results.HarmonicMission.MTOM/1e3,'rx');
plotline(1,1) = 0;
plotline(1,2) = OEM/1e3;
plotline(1,3) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(1,4) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(2,1) = obj.Aircraft.Requirements.Range;
plotline(2,2) = OEM/1e3;
plotline(2,3) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(2,4) = obj.Results.HarmonicMission.MTOM/1e3;

for i =1:missionCount
    plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,OEM/1e3,'bo');
    plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,(OEM+obj.Results.InputMissions{i}.PLM)/1e3,'bs');
    h2 = plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,obj.Results.InputMissions{i}.TOM/1e3,'bx');
    plotline(i+2,1) = obj.Aircraft.MissionRequirements.Mission{i}.Range;
    plotline(i+2,2) = OEM/1e3;
    plotline(i+2,3) = (OEM+obj.Results.InputMissions{i}.PLM)/1e3;
    plotline(i+2,4) = obj.Results.InputMissions{i}.TOM/1e3;
end
plotline = sortrows(plotline);

h3 = plot(plotline(:,1),plotline(:,2),'k-.');
h4 = plot(plotline(:,1),plotline(:,3),'k--');
h5 = plot(plotline(:,1),plotline(:,4),'k-');
% yl = ylim;
% ylim([0 yl(2)]);
title('Class 1 Payload - Range')
xlabel('Range [km]')
ylabel('Aircraft mass [t]')
legend([h1 h2 h3 h4 h5],{'Harmonic Mission','Input Mission(s)','OEM','Payload','TOM'},'Location','Best')

obj.showMessage(['MTOM = ' num2str(round(MTOM/1e3,2)) 't OEM = ' num2str(round(OEM/1e3,2)) 't FF = '  num2str(obj.Results.HarmonicMission.FFTotal)]); 

% set the most current weight estimation method to Class 1 for calling weight results in other modules 
obj.Aircraft.WeightMethod = 'Class1WeightEstimation';

run@SizingModule(obj);
end

%% function calculates the new harmonic range based upon a MTOM required for a lower payload mission
function HarmRange = HarmonicRange(obj,MTOM,OEM,maxPLM,maxPLMindex,ResFuelMass)
% requirements of the max payload mission
missReq = obj.Aircraft.MissionRequirements.Mission{maxPLMindex}; 
cruiseAlt = missReq.Altitude;
cruiseATM = Atmosphere(cruiseAlt);
cruiseSpeed = missReq.CruiseSpeed;
cruiseMach = missReq.CruiseMach;

% fuel mass that is available for the harmonic mission based upon MTOM
% FM_H = MTOM-OEM-maxPLM;
% FFtotal_H = FM_H/MTOM;
% FFmiss_H = FFtotal_H/(1+missionResFF_miss(maxPLMindex));
FFtotal_H = 1-(OEM+maxPLM)/MTOM;
FFmiss_H = (FFtotal_H*MTOM-ResFuelMass)/MTOM;


relTemp = cruiseATM.Temperature / obj.missionConstants.seaATM.Temperature;           % Relative temperature
dH_e    = cruiseAlt + cruiseSpeed^2 / 2 / obj.missionConstants.seaATM.Gravity;       % Change in energy height

switch obj.missionConstants.engineType
    case 'TurboFan'
        %torenbeek 2013 3.12
        OEF = 0.2816*cruiseMach/(obj.missionConstants.cruiseSFC/sqrt(relTemp));     
        
        lostRange = 0.8 * dH_e * obj.missionConstants.cruiseLD;     % ESDU 74018
        rangePar = OEF * obj.missionConstants.cruiseLD;
        % new harmonic range
        HarmRange = ((FFmiss_H*obj.missionConstants.H_g*rangePar)/(1-0.5*FFmiss_H) - lostRange)/1000;
        
    case {'TurboProp','DuctedFan'}
        %torenbeek cp needs N/s/W for H_g in m
        OEF = obj.missionConstants.CruisepropEff  / ((obj.missionConstants.cruiseBSFC/3600/1000/1000*obj.missionConstants.seaATM.Gravity) * (obj.missionConstants.H_g));
        lostRange = 0.4 * dH_e * obj.missionConstants.cruiseLD;     % ESDU 77015
        rangePar = OEF * obj.missionConstants.cruiseLD;
        % new harmonic range
        HarmRange = ((FFmiss_H*obj.missionConstants.H_g*rangePar)/(1-0.5*FFmiss_H) - lostRange)/1000;
end

end

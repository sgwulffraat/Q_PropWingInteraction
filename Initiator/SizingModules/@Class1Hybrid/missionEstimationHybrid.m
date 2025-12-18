function [M,MA,s,aircraft,WPdes] = missionEstimationHybrid(obj,missionNumber,MA_in,a,p,m,const,s,f,WPdes,WSdes,AEROdes)
% Function to estimate the required fuel and takeoff mass for each mission

% Mission altidude, speed and range requirements
if isfield(obj.Aircraft.MissionRequirements.Mission{missionNumber}, 'Altitude')
    cruiseAlt = obj.Aircraft.MissionRequirements.Mission{missionNumber}.Altitude;
    cruiseATM = Atmosphere(cruiseAlt);
else
    error('Please specify Altitude for each mission')
end

if isfield(obj.Aircraft.MissionRequirements.Mission{missionNumber}, 'CruiseMach')
    cruiseMach  = obj.Aircraft.MissionRequirements.Mission{missionNumber}.CruiseMach;
    cruiseSpeed = cruiseMach * cruiseATM.SpeedOfSound;
    obj.Aircraft.MissionRequirements.Mission{missionNumber}.CruiseSpeed = cruiseSpeed;
elseif isfield(obj.Aircraft.MissionRequirements.Mission{missionNumber}, 'CruiseSpeed')
    cruiseSpeed = obj.Aircraft.MissionRequirements.Mission{missionNumber}.CruiseSpeed;
    cruiseMach  = cruiseSpeed / cruiseATM.SpeedOfSound;
    obj.Aircraft.MissionRequirements.Mission{missionNumber}.CruiseMach = cruiseMach;
else
    error('Please specify CruiseSpeed or CruiseMach for each mission')
end

if isfield(obj.Aircraft.MissionRequirements.Mission{missionNumber}, 'Range')
    Range = obj.Aircraft.MissionRequirements.Mission{missionNumber}.Range * 1000;
else
    error('Please specify Range for each mission')
end

PLM = obj.Aircraft.MissionRequirements.Mission{missionNumber}.PayloadMass;

% Mission characteristics
MA_in.PL = PLM;                                % Payload [kg]  SR
MA_in.R = Range;                               % Range [m]     SR
MA_in.h = cruiseAlt;
MA_in.M = cruiseMach;

% calculate fuel/battery required for given range
a.Engines = obj.Aircraft.findPart('Engine');                                  % Call the engines

% Correction for landing gear (0 if mounted under wing, -0.05 if not
% mounted under wing
if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
    if ~strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
        Klg = -0.05;
    else
        Klg = 0;
    end
else
    Klg = -0.05;
end    
% Correction if composites are used
if obj.Aircraft.ConfigurationParameters.CompositeStructures(2) ==1
    Kcomp = obj.Controller.getSetting('CompositeCorrection');
    Kcomp = Kcomp(2);
else
    Kcomp = 1;
end
a.Klg = Klg;
a.Kcomp = Kcomp;
if isfield(obj.ModuleInput,'WeightResults')
    a.WeightResults = obj.ModuleInput.WeightResults;
else
    a.WeightResults = [];
end

[M,MA,s,aircraft,WPdes] = obj.MissionAnalysisClass1Hybrid(a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes);



WfStart = MA.EF.E_f_TaxiOut/p.SE.f*const.g;

%%  Calculate Masses
TOM = M.TOM; 
totalFuel    = M.f ;                             % Total fuel mass (Mission + Reserve)
missionFuel  = M.f_miss;                            % Mission fuel mass, without reserves
reserveFuel  = totalFuel - missionFuel;             % Reserve fuel mass
rampMass     = TOM + WfStart;
zeroFuelMass = M.ZFM;
resFF = reserveFuel/zeroFuelMass;
resFF_missionFuel = reserveFuel/missionFuel;
DesignLandingMass = TOM - missionFuel;

if isnan(obj.Controller.getSetting('MaxLandingMassRatio'))
    MaxLandingMass    = (0.2 + 0.9 * exp(-Range /1854e3)) ...   % Torenbeek, p.275
        * (TOM - zeroFuelMass) + zeroFuelMass;
else
    MaxLandingMass = obj.Controller.getSetting('MaxLandingMassRatio')*TOM;
end


%% Write Results
MissionName = removeSpaces(obj.Aircraft.MissionRequirements.Mission{missionNumber}.Name);
obj.MissRes.(MissionName).WfStart = WfStart;
obj.MissRes.(MissionName).TOM = M.TOM;
obj.MissRes.(MissionName).PLM = PLM;
obj.MissRes.(MissionName).FM   = M.f;

obj.MissRes.(MissionName).ZFM  = M.ZFM; %Should also include the battery mass
obj.MissRes.(MissionName).DLM = DesignLandingMass;
obj.MissRes.(MissionName).MLM = MaxLandingMass;
obj.MissRes.(MissionName).MRM = rampMass;

obj.MissRes.(MissionName).ReserveFuel = reserveFuel;

obj.MissRes.(MissionName).FFMission = M.f_miss/M.TOM;
obj.MissRes.(MissionName).FFRes = resFF;
obj.MissRes.(MissionName).resFF_missionFuel = resFF_missionFuel;

obj.MissRes.(MissionName).FFTotal = MA.FF_tot;
obj.MissRes.(MissionName).DOH_miss = MA.DOH_miss;
obj.MissRes.(MissionName).DOH_tot = MA.DOH_tot; % NB: also includes extra energy available if battery is sized for power, not only the energy used during the nominal+diversion mission & reserves
obj.MissRes.(MissionName).FFbat = M.bat/M.TOM;
obj.MissRes.(MissionName).FFfuel = M.f/M.TOM;
obj.MissRes.(MissionName).FFbat_exdiv = M.bat_miss/M.TOM;
obj.MissRes.(MissionName).FFfuel_exdiv = M.f_miss/M.TOM;
obj.MissRes.(MissionName).MBat = M.bat;
obj.MissRes.(MissionName).MFuell = M.f;
obj.MissRes.(MissionName).MBat_exdiv = M.bat_miss;
obj.MissRes.(MissionName).MFuell_exdiv = M.f_miss;
end



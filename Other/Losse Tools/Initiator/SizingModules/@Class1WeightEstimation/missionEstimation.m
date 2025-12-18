function missionEstimation(obj,missionNumber,OEM)
% Function to estimate the required fuel and takeoff mass for each mission
%
% Written by    : Arne Slingerland (2013)
% Major updates : Malcom Brown (2015)

%% Constants perviously determined
engineType = obj.missionConstants.engineType;
H_g        = obj.missionConstants.H_g;
if isfield(obj.Aircraft.PerformanceParameters,'SFC')
    cruiseSFC  = obj.missionConstants.cruiseSFC;
elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
    cruiseBSFC  = obj.missionConstants.cruiseBSFC;
end
FFTaxi     = obj.missionConstants.FFTaxi;
FFStartUp  = obj.missionConstants.FFStartUp;
cruiseLD   = obj.missionConstants.cruiseLD;
seaATM     = obj.missionConstants.seaATM;
divRange   = obj.missionConstants.divRange;
LoiterTime = obj.missionConstants.LoiterTime;
resFuelFrac   = obj.missionConstants.resFuelFrac;
ExtensionTime = obj.missionConstants.ExtensionTime;


%% Mission altidude, speed and range requirements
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

if isfield(obj.missionConstants, 'CruisepropEff')
    CruisepropEff = obj.missionConstants.CruisepropEff;
end


%% Calculations
% Torenbeek Method to calculate fuel fractions for verification purposes
% only.
%
% FF1 = obj.missionConstants.FFStartUp;
% FF2 = obj.missionConstants.FFTaxi;
% FF3 = obj.Controller.getSetting('FFTakeoff');
% FF4 = obj.Controller.getSetting('FFClimb');
%
% FF5 = 1/(exp((Range*9.81*16.06/1000/1000)/(cruiseATM.SpeedOfSound*cruiseMach*cruiseLD)));
%
% FF6 = 1/(exp((divRange*9.81*16.06/1000/1000)/(cruiseATM.SpeedOfSound*0.78*obj.missionConstants.loiterLD)));
% FF7 = 1/(exp((LoiterTime*9.81*16.06/1000/1000)/obj.missionConstants.loiterLD));
% FF8 = obj.Controller.getSetting('FFDescent');
% FF9=0.992;
% totalFFMe = 1-FF1*FF2*FF3*FF4*FF5*FF6*FF7*FF8*FF9;


%% Determine fuel fraction
relTemp = cruiseATM.Temperature / seaATM.Temperature;           % Relative temperature
dH_e    = cruiseAlt + cruiseSpeed^2 / 2 / seaATM.Gravity;       % Change in energy height
PLM = obj.Aircraft.MissionRequirements.Mission{missionNumber}.PayloadMass;

switch engineType
    %OEF = overall engine efficiency (approx 35% for jets, careful with
    %units) (Torenbeek 2013: needs Ct = (N/s)/N (initiator uses lbs/h/lbf for
    %turbofan and g/kwh for turboprop)
    case 'TurboFan' %torenbeek 2013 3.12
        OEF = 0.2816*cruiseMach/(cruiseSFC/sqrt(relTemp));
        lostRange = 0.8 * dH_e * cruiseLD;     % ESDU 74018
    case {'TurboProp','DuctedFan'}
        %torenbeek cp needs N/s/W for H_g in m
        OEF = CruisepropEff / ((cruiseBSFC/3600/1000/1000*seaATM.Gravity) * (H_g));   
        lostRange = 0.4 * dH_e * cruiseLD;     % ESDU 77015  %change to 0.4 !!!!!!!1

end
rangePar = OEF * cruiseLD;

missionFF  = (Range + lostRange) / (H_g * rangePar + 0.5 * (Range + lostRange));% Wf_mission/Wto

resFFext   = ExtensionTime * cruiseSpeed / Range;
resFFdiv   = 1.2 * divRange / Range;
resFFltr   = 0.2 * (LoiterTime/3600) * H_g / Range * (1 - missionFF);
resFFfrac  = resFuelFrac;
resFF_missionFuel      = resFFext + resFFdiv + resFFltr + resFFfrac;                                    % Wfres/Wf_mission

totalFF    = (missionFF + resFF_missionFuel * missionFF);



%%  Calculate Masses
TOM = (OEM + PLM)/(1-totalFF);
rampMass     = TOM / (FFStartUp * FFTaxi);
totalFuel    = TOM * totalFF ;                             % Total fuel mass (Mission + Reserve)
missionFuel  = TOM * missionFF;                            % Mission fuel mass, without reserves
reserveFuel  = missionFuel * resFF_missionFuel;             % Reserve fuel mass
% resFF        = reserveFuel/TOM;                            % Re-defining res FF in terms of MTOM for easier use
zeroFuelMass = rampMass - totalFuel;
resFF = reserveFuel/zeroFuelMass;
DesignLandingMass = TOM - missionFuel;

if isnan(obj.missionConstants.MLMratio)
    MaxLandingMass    = (0.2 + 0.9 * exp(-Range /1854e3)) ...   % Torenbeek, p.275
        * (TOM - zeroFuelMass) + zeroFuelMass;
else
    MaxLandingMass = obj.missionConstants.MLMratio*TOM;
end


%% Write Results
MissionName = removeSpaces(obj.Aircraft.MissionRequirements.Mission{missionNumber}.Name);
obj.MissRes.(MissionName).TOM = TOM;
obj.MissRes.(MissionName).PLM = PLM;
obj.MissRes.(MissionName).FM   = totalFuel;
obj.MissRes.(MissionName).ZFM  = zeroFuelMass;
obj.MissRes.(MissionName).MRM = rampMass;
obj.MissRes.(MissionName).DLM = DesignLandingMass;
obj.MissRes.(MissionName).MLM = MaxLandingMass;
obj.MissRes.(MissionName).ReserveFuel = reserveFuel;
obj.MissRes.(MissionName).FFMission = missionFF;
obj.MissRes.(MissionName).FFRes = resFF;
obj.MissRes.(MissionName).resFF_missionFuel = resFF_missionFuel;
obj.MissRes.(MissionName).FFTotal = totalFF;



function run(obj)
% Run method for the WingThrustLoading module. Separate functions exist for
% different cases (TurboFan / TurboProp engines).
% 
% Written by: Arne Slingerland (2013)

%% Input data

if isfield(obj.ModuleInput,'WeightResults')
    obj.WeightResults = obj.ModuleInput.WeightResults;
else
    obj.WeightResults = obj.Controller.getModuleResults('Class1WeightEstimation');
end

% Determine what drag breakdown method should be used

if ~isfield(obj.ModuleInput,'DragMethod')
    % AVLVLM, parasite drag or wave drag modules not run therefore no drag module results
    % need to use the empirical drag calculations
    obj.InputData.DragMethod = 'Empirical';
else
    % Analytical drag module has been run and as such the actual drag polar can be used
    obj.InputData.DragMethod = obj.ModuleInput.DragMethod;
    obj.InputData.DragModuleHandle = obj.Controller.getModuleHandle('DragModule');
end

% Atmospheric Data
obj.InputData.CruiseATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
obj.InputData.SeaATM    = Atmosphere(0);

% Engine data
obj.InputData.Engines     = obj.Aircraft.findPart('Engine',true);
obj.InputData.EngineType  = obj.InputData.Engines{1}.Type;
obj.InputData.BypassRatio = obj.InputData.Engines{1}.BypassRatio;
obj.InputData.EngineCount = length(obj.InputData.Engines);
if strcmp(obj.InputData.EngineType, 'TurboProp') || strcmp(obj.InputData.EngineType, 'DuctedFan')
    obj.InputData.CruisePropEff = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
    obj.InputData.ClimbPropEff = obj.Aircraft.PerformanceParameters.ClimbPropEfficiency;
end
TOfactor = obj.ModuleInput.TOconstraintEmpiricalFactor;
if strcmpi(obj.Aircraft.Type,'Bizjet')
	TOfactor = TOfactor * 1.182;
end
obj.InputData.TOfactor = TOfactor;

% Input needed for Drag Polar Estimation
obj.InputData.WingAspectRatio = obj.Aircraft.ConfigurationParameters.WingAspectRatio;

if isfield(obj.ModuleInput, 'SpanEfficiency')
    obj.InputData.SpanEfficiency = obj.ModuleInput.SpanEfficiency;
else
    obj.InputData.SpanEfficiency = obj.Controller.getSetting('SpanEfficiencyEstimate_Clean');
end

if strcmp(obj.InputData.DragMethod,'Analytical') 
    obj.InputData.CDmin = obj.ModuleInput.CDmin;
    obj.InputData.CLmin = obj.ModuleInput.CLmin;
%     k = 1 / (pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency);
%     CL = sqrt(k*(obj.InputData.CDmin + k * obj.InputData.CLmin^2)) / k;  % CL for which the value of L/D is maximal
%     CD = obj.InputData.CDmin + k * (CL - obj.InputData.CLmin)^2;         % Corresponding value of CD   
    obj.InputData.LDmax = obj.Aircraft.PerformanceParameters.LDmax;
else
    obj.InputData.CDmin = pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency / ...
        (4 * obj.Aircraft.PerformanceParameters.LDmax^2);
    obj.InputData.CLmin = 0;
    obj.InputData.LDmax = obj.Aircraft.PerformanceParameters.LDmax;
end

% if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput, 'CD0')
%     obj.InputData.CD0 = obj.ModuleInput.CD0;
%     obj.InputData.LDmax = 0.5 * sqrt(pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency / ...
%         obj.InputData.CD0);
% else
%     obj.InputData.CD0 = pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency / ...
%         (4 * obj.Aircraft.PerformanceParameters.LDmax^2);
%     obj.InputData.LDmax = obj.Aircraft.PerformanceParameters.LDmax;
% end

if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput, 'CLmaxClean')
    obj.InputData.CLmaxClean = obj.ModuleInput.CLmaxClean;
else
    obj.InputData.CLmaxClean = obj.Aircraft.PerformanceParameters.CLmaxClean;
end

obj.InputData.CLmaxTakeOff   = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
obj.InputData.CLmaxLanding = obj.Aircraft.PerformanceParameters.CLmaxLanding;

obj.InputData.SpanEfficiencyIncrement_LandingFlaps = obj.Controller.getSetting('SpanEfficiencyIncrement_LandingFlaps');
obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps = obj.Controller.getSetting('SpanEfficiencyIncrement_TakeOffFlaps');
obj.InputData.CD0increment_LandingGear  = obj.Controller.getSetting('CD0increment_LandingGear');
obj.InputData.CD0increment_LandingFlaps = obj.Controller.getSetting('CD0increment_LandingFlaps');
obj.InputData.CD0increment_TakeOffFlaps = obj.Controller.getSetting('CD0increment_TakeOffFlaps');
obj.InputData.CD0increment_Compressibility = obj.Controller.getSetting('CD0increment_Compressibility');

if isfield(obj.Aircraft.Requirements, 'AbsoluteCeiling')
    obj.InputData.h_abs = obj.Aircraft.Requirements.AbsoluteCeiling;
else
    switch obj.InputData.EngineType
        case 'TurboFan'
            obj.InputData.h_abs = obj.Controller.getSetting('DefaultAbsoluteCeilingTurboFan');
        case {'TurboProp','DuctedFan'}
            obj.InputData.h_abs = obj.Controller.getSetting('DefaultAbsoluteCeilingTurboProp');
    end
end

% Fraction of MTOM at which Cruise Requirements should be met
obj.InputData.CruiseReqMTOM = obj.Controller.getSetting('CruiseReqMTOM');

% Max Cont. Power / Take-off power
obj.InputData.MaxContPowerSetting = obj.Controller.getSetting('MaxContPowerSetting');

%% Get Requirements

% Fuel Tank scaling
obj.Requirements.FuelTankVolumeConstraint = obj.ModuleInput.FuelTankVolumeConstraint;
obj.Results.FuelTankVolumeConstraint = obj.ModuleInput.FuelTankVolumeConstraint;

% Get Airworthiness Classification
if isfield(obj.Aircraft.Requirements, 'AirworthinessRegulations')
    obj.Requirements.AirworthinessRegulations = obj.Aircraft.Requirements.AirworthinessRegulations;
    if ~strcmpi(obj.Requirements.AirworthinessRegulations, 'FAR-25') && ... 
            ~strcmpi(obj.Requirements.AirworthinessRegulations, 'FAR-23')
        error('Unknown AirworthinessRegulations')
    end
else
    error('Please specify AirworthinessRegulations')
end

% Take-off Distance
if isfield(obj.Aircraft.Requirements, 'TakeOffDistance')
    obj.Requirements.TakeOffDistance = obj.Aircraft.Requirements.TakeOffDistance;
else
    error('Please specify TakeOffDistance')
end

% Landing Distance
if isfield(obj.Aircraft.Requirements, 'LandingDistance')&& isfield(obj.Aircraft.Requirements, 'ApproachSpeed')
    %critical requirement needs to be deduced in modules!
    obj.Requirements.LandingDistance = obj.Aircraft.Requirements.LandingDistance;
    obj.Requirements.ApproachSpeed = obj.Aircraft.Requirements.ApproachSpeed;
elseif isfield(obj.Aircraft.Requirements, 'LandingDistance') 
    obj.Requirements.LandingDistance = obj.Aircraft.Requirements.LandingDistance;
elseif isfield(obj.Aircraft.Requirements, 'ApproachSpeed')
    obj.Requirements.ApproachSpeed = obj.Aircraft.Requirements.ApproachSpeed;
else
    error('Please specify LandingDistance or Approach Speed')
end

% Take-off/landing altitude
if isfield(obj.Aircraft.Requirements, 'MaxTakeOffLandingAltitude')
    TakeOffAltitude   = obj.Aircraft.Requirements.MaxTakeOffLandingAltitude;
    obj.InputData.TakeOffATM = Atmosphere(TakeOffAltitude);
else
    obj.InputData.TakeOffATM = Atmosphere(0);
end

% Wingspan Limitations
MaxWingSpan = [];
if isfield(obj.Aircraft.Requirements, 'AirportClassification')
    AirportClass = obj.Aircraft.Requirements.AirportClassification;
    AirportClass = (strrep(strrep(AirportClass,'-','_'),'.','_'));
    span = obj.Regulations.(['AirportClass' AirportClass '_maxwingspan']);
    MaxWingSpan  = [MaxWingSpan span];
end

if isfield(obj.Aircraft.Requirements, 'MaxWingSpan')
    MaxWingSpan = [MaxWingSpan obj.Aircraft.Requirements.MaxWingSpan];
end

if ~isempty(MaxWingSpan)
    obj.Requirements.MaxWingSpan = min(MaxWingSpan);
else
    obj.Requirements.MaxWingSpan = obj.Controller.getSetting('MaxWingSpanDefault');
end

% Climb Requirements following from Airworthiness Requirements
switch upper(obj.Requirements.AirworthinessRegulations)
    case 'FAR-25'       
        obj.Requirements.ClimbGrad_BalkedLanding_AEO = obj.Regulations.FAR25_119_ClimbGradAEO;        
        switch obj.InputData.EngineCount          
            case 2
                obj.Requirements.ClimbGrad_Init_OEI          = obj.Regulations.FAR25_111c_ClimbGradOEI_2eng;
                obj.Requirements.ClimbGrad_Trans_OEI         = obj.Regulations.FAR25_121a_ClimbGradOEI_2eng;
                obj.Requirements.ClimbGrad_SecSegm_OEI       = obj.Regulations.FAR25_121b_ClimbGradOEI_2eng;
                obj.Requirements.ClimbGrad_EnRoute_OEI       = obj.Regulations.FAR25_121c_ClimbGradOEI_2eng;
                obj.Requirements.ClimbGrad_BalkedLanding_OEI = obj.Regulations.FAR25_121d_ClimbGradOEI_2eng;
            case 3
                obj.Requirements.ClimbGrad_Init_OEI          = obj.Regulations.FAR25_111c_ClimbGradOEI_3eng;
                obj.Requirements.ClimbGrad_Trans_OEI         = obj.Regulations.FAR25_121a_ClimbGradOEI_3eng;
                obj.Requirements.ClimbGrad_SecSegm_OEI       = obj.Regulations.FAR25_121b_ClimbGradOEI_3eng;
                obj.Requirements.ClimbGrad_EnRoute_OEI       = obj.Regulations.FAR25_121c_ClimbGradOEI_3eng;
                obj.Requirements.ClimbGrad_BalkedLanding_OEI = obj.Regulations.FAR25_121d_ClimbGradOEI_3eng;
            otherwise % 4 or more egines - more than 4 is not covered in FAR25 but assuming same as 4 engines
                obj.Requirements.ClimbGrad_Init_OEI           = obj.Regulations.FAR25_111c_ClimbGradOEI_4eng;
                obj.Requirements.ClimbGrad_Trans_OEI          = obj.Regulations.FAR25_121a_ClimbGradOEI_4eng;
                obj.Requirements.ClimbGrad_SecSegm_OEI        = obj.Regulations.FAR25_121b_ClimbGradOEI_4eng;
                obj.Requirements.ClimbGrad_EnRoute_OEI        = obj.Regulations.FAR25_121c_ClimbGradOEI_4eng;
                obj.Requirements.ClimbGrad_BalkedLanding_OEI  = obj.Regulations.FAR25_121d_ClimbGradOEI_4eng;
        end        
    case 'FAR-23'
        if (obj.InputData.EngineCount == 1) || (obj.WeightResults.HarmonicMission.MTOM < lb2kg(6000))
            obj.Requirements.StallSpeedLanding = kts2ms(obj.Regulations.FAR23_StallSpeed);
        end
end

% Stall Speed Requirements by user
if isfield(obj.Aircraft.Requirements, 'StallSpeedLanding')
    StallSpeed = obj.Aircraft.Requirements.StallSpeedLanding;
    if (~isfield(obj.Requirements, 'StallSpeedLanding')) || (obj.Requirements.StallSpeedLanding > StallSpeed)
        obj.Requirements.StallSpeedLanding = StallSpeed;
    end
end

if isfield(obj.Aircraft.Requirements, 'StallSpeedTakeOff')
    obj.Requirements.StallSpeedTakeOff = obj.Aircraft.Requirements.StallSpeedTakeOff;
end

if isfield(obj.Aircraft.Requirements, 'StallSpeedClean')
    obj.Requirements.StallSpeedClean = obj.Aircraft.Requirements.StallSpeedClean;
end

% Time-to-climb requirement
if isfield(obj.Aircraft.Requirements, 'TimeToClimb')
    if length(obj.Aircraft.Requirements.TimeToClimb) ~= 2
        warning('TimeToClimb Requirement needs 2 values as input: time [minutes] and altitude [meter]. Requirement is currently ignored.')
    else
        obj.Requirements.TimeToClimb.Time     = obj.Aircraft.Requirements.TimeToClimb(1) * 60; % Minutes --> seconds
        obj.Requirements.TimeToClimb.Altitude = obj.Aircraft.Requirements.TimeToClimb(2);
    end
end

% Service Ceiling Requirements
if isfield(obj.Aircraft.Requirements, 'ServiceCeiling')
    obj.Requirements.ServiceCeiling.ATM  = Atmosphere(obj.Aircraft.Requirements.ServiceCeiling);
    switch obj.InputData.EngineType
        case 'TurboProp'
            obj.Requirements.ServiceCeiling.ClimbRate = ft2m(obj.Controller.getSetting('ServiceCeilingRoC_Prop'))/60; % [fpm] -> [m/s]
        case {'TurboFan','DuctedFan'}
            obj.Requirements.ServiceCeiling.ClimbRate = ft2m(obj.Controller.getSetting('ServiceCeilingRoC_Jet'))/60;  % [fpm] -> [m/s]
    end
end

% Absolute Ceiling
if isfield(obj.Aircraft.Requirements, 'AbsoluteCeiling')
    obj.Requirements.AbsoluteCeiling.ATM = Atmosphere(obj.Aircraft.Requirements.AbsoluteCeiling);
end

if isfield(obj.Aircraft.Requirements,'OEICeiling')
    obj.Requirements.OEICeiling.ATM = Atmosphere(obj.Aircraft.Requirements.OEICeiling);
end

% Rate-of-climb requirement
if isfield(obj.Aircraft.Requirements, 'RateOfClimb')
    if length(obj.Aircraft.Requirements.RateOfClimb) ~= 2
        warning('RateOfClimb Requirements needs 2 values as input: RateOfClimb [m/s] and Altitude [m]. Requirement is currently ignored')
    else
        obj.Requirements.RateOfClimb.RateOfClimb = obj.Aircraft.Requirements.RateOfClimb(1);
        obj.Requirements.RateOfClimb.ATM = Atmosphere(obj.Aircraft.Requirements.RateOfClimb(2));
    end    
end

% Maneuvering Requirements
if isfield(obj.Aircraft.Requirements, 'MaxLoadFactor')
    if length(obj.Aircraft.Requirements.MaxLoadFactor) ~= [3,4] %#ok<BDSCA>
        warning('MaxLoadFactor Requirement needs 3/4 values as input: MaxLoadFactor [-], Speed [m/s], Altitude [m], Mass [fraction of MTOM] (optional). Requirement is currently ignored')
    else
        obj.Requirements.MaxLoadFactor.MaxLoadFactor = obj.Aircraft.Requirements.MaxLoadFactor(1);
        obj.Requirements.MaxLoadFactor.Speed         = obj.Aircraft.Requirements.MaxLoadFactor(2);
        obj.Requirements.MaxLoadFactor.ATM           = Atmosphere(obj.Aircraft.Requirements.MaxLoadFactor(3));
        if length(obj.Aircraft.Requirements.MaxLoadFactor) == 4
            MTOMfraction = obj.Aircraft.Requirements.MaxLoadFactor(4);
            MTOM = obj.WeightResults.HarmonicMission.MTOM;
            obj.Requirements.MaxLoadFactor.Mass = MTOMfraction * MTOM;
        else
            obj.Requirements.MaxLoadFactor.Mass      = obj.WeightResults.HarmonicMission.MTOM;
        end
    end
end

if isfield(obj.Aircraft.Requirements, 'TurnRate')
    if length(obj.Aircraft.Requirements.TurnRate) ~= [3,4] %#ok<BDSCA>
        warning('TurnRate Requirement needs 3/4 values as input: TurnRate [rad/sec], Speed [m/s], Altitude [m], Mass [fraction of MTOM] (optional). TurnRate requirements are currently ignored.')
    else
        obj.Requirements.TurnRate.TurnRate = obj.Aircraft.Requirements.TurnRate(1);
        obj.Requirements.TurnRate.Speed    = obj.Aircraft.Requirements.TurnRate(2);
        obj.Requirements.TurnRate.ATM      = Atmosphere(obj.Aircraft.Requirements.TurnRate(3));
        if length(obj.Aircraft.Requirements.TurnRate) == 4
            MTOMfraction = obj.Aircraft.Requirements.TurnRate(4);
            MTOM = obj.WeightResults.HarmonicMission.MTOM;
            obj.Requirements.TurnRate.Mass = MTOMfraction * MTOM;
        else
            obj.Requirements.TurnRate.Mass = obj.WeightResults.HarmonicMission.MTOM;
        end
    end
end

%% Run Sizing

switch obj.InputData.EngineType
    %hybrid switch made in module dependencies and design convergence; now
    %in separate module for hybrid class 1 sizing
    case 'TurboFan'
        obj.turboFanConstraints;
    case {'TurboProp','DuctedFan'}
        obj.propConstraints;
end

if isfield(obj.Aircraft.ConfigurationParameters, 'WingSpan')
    disp('Adjusting aspect ratio');
    wingArea = obj.WeightResults.HarmonicMission.MTOM*obj.InputData.SeaATM.Gravity / obj.Results.WS;
    aspectRatio = obj.Aircraft.ConfigurationParameters.WingSpan ^ 2 / wingArea;
    obj.Aircraft.ConfigurationParameters.WingAspectRatio = aspectRatio;
end

obj.Requirements = struct;
obj.InputData = struct;
obj.WeightResults = struct;

run@SizingModule(obj);

end
function propConstraints(obj)
% Function to estimate the design point (Wingloading W/S and ThrustLoading
% T/W) and calculate the constraints following from different requirements. 
% Constraints and design point are plotted. This function is valid for
% prop aircraft.
% 
% Written by: Arne Slingerland (2014)
% Modified by: Nick van den Dungen (2016-2017)
% Corrected by: Maurice Hoogreef (2017)

%% Constraints

labels{1} = 'Design Space';

% Lower Wingloading Limits
if obj.ModuleInput.MaxSpanConstraintActive
    [WSminPlot,labels{end+1}] = obj.maxWingSpanConstraint;
    WSmin(1) = WSminPlot;
else
    [WSminPlot,labels{end+1}] = obj.maxWingSpanConstraint;
    WSmin(1) = 0.5*WSminPlot;
    labels{end} = strcat(labels{end}, ' (Inactive)');
end

MLM = obj.WeightResults.HarmonicMission.MLM;
MTOM = obj.WeightResults.HarmonicMission.MTOM;
% Upper Wingloading Limits
WSmax = [];
if isfield(obj.Requirements, 'LandingDistance')
%     [WSmax(1), labels{end+1}] = obj.landingDistanceConstraint;
    [WSmax(end+1), labels{end+1}] = obj.landingDistanceConstraintTorenbeek;
end
if isfield(obj.Requirements, 'ApproachSpeed')
    CLmax = obj.InputData.CLmaxLanding;
    Vapp = obj.Requirements.ApproachSpeed;
    Vs = Vapp/1.23; %% used 1.23 as opposed to the usual 1.3 (Roskam part 1) on request of R. Vos since design id for 1g stall conditions
    rho = obj.InputData.TakeOffATM.Density;
    WSmax(end+1) = 0.5 * rho * Vs^2 * CLmax * (MTOM / MLM);
    labels{end+1} = ['V_{app} = ' num2str(Vapp) ', C_{L_{max}} = ' num2str(CLmax)];
end

[WSmax(end+1), labels{end+1}] = obj.maxCruiseLiftCoefficient;

if WSmax(end) < WSmin(1)
    error('No feasible solution (max CL during cruise). Consider decreasing the aspect ratio, Mach number or cruise altitude.');
end

% Sometimes max (W/S) during landing is lower than min (W/S), leaving no
% feasible solution. If that happens, CLmax during landing is increased
% until there is a feasible solution.
if isfield(obj.Requirements, 'LandingDistance') &&~isfield(obj.Requirements, 'ApproachSpeed')&& WSmax(1) < WSmin(1)
    maxCLmaxLanding = obj.Controller.getSetting('MaxCLmaxLanding');
    while (obj.InputData.CLmaxLanding <= maxCLmaxLanding) && (WSmax(1) < WSmin(1))        
        obj.InputData.CLmaxLanding = obj.InputData.CLmaxLanding + 0.2;
        WSmax(1) = obj.landingDistanceConstraint;
    end
    if WSmax(1) < WSmin(1)
        error('No feasible solution (CLmax during landing). Consider decreasing the aspect ratio or allowed CL_max during landing, or increasing landing field length.')
    end
    obj.Aircraft.PerformanceParameters.CLmaxLanding = obj.InputData.CLmaxLanding;
    obj.showMessage(['CLmaxLanding was too low for current configuration, increased to: ' num2str(obj.InputData.CLmaxLanding)]);
end

if ~isfield(obj.Requirements, 'LandingDistance')&& isfield(obj.Requirements, 'ApproachSpeed') && WSmax(1) < WSmin(1)
    maxCLmaxLanding = obj.Controller.getSetting('MaxCLmaxLanding');
    while (obj.InputData.CLmaxLanding <= maxCLmaxLanding) && (WSmax(1) < WSmin(1))        
        obj.InputData.CLmaxLanding = obj.InputData.CLmaxLanding + 0.2;
        WSmax(1) = 0.5 * rho * Vs^2 * obj.InputData.CLmaxLanding * (MTOM / MLM);    
    end
    if WSmax(1) < WSmin(1)
        error('No feasible solution (CLmax during landing). Consider decreasing the aspect ratio or allowed CL_max during landing, or increasing landing field length.')
    end
    obj.Aircraft.PerformanceParameters.CLmaxLanding = obj.InputData.CLmaxLanding;
    obj.showMessage(['CLmaxLanding was too low for current configuration, increased to: ' num2str(obj.InputData.CLmaxLanding)]);
end

if isfield(obj.Requirements, 'LandingDistance') && isfield(obj.Requirements, 'ApproachSpeed') && (WSmax(2) < WSmin(1) || WSmax(1) < WSmin(1) )
    maxCLmaxLanding = obj.Controller.getSetting('MaxCLmaxLanding');
    while (obj.InputData.CLmaxLanding <= maxCLmaxLanding) && ((WSmax(2) < WSmin(1)) || (WSmax(1) < WSmin(1)))
        obj.InputData.CLmaxLanding = obj.InputData.CLmaxLanding + 0.2;
        WSmax(1) = obj.landingDistanceConstraint;
        WSmax(2) = 0.5 * rho * Vs^2 * obj.InputData.CLmaxLanding * (MTOM / MLM);
    end
    if (WSmax(2) || WSmax(1)) < WSmin(1)
        error('No feasible solution (CLmax during landing). Consider decreasing the aspect ratio or allowed CL_max during landing, or increasing landing field length.')
    end
    obj.Aircraft.PerformanceParameters.CLmaxLanding = obj.InputData.CLmaxLanding;
    obj.showMessage(['CLmaxLanding was too low for current configuration, increased to: ' num2str(obj.InputData.CLmaxLanding)]);
end

if isfield(obj.Requirements, 'StallSpeedLanding')
    CLmax = obj.InputData.CLmaxLanding;
    V = obj.Requirements.StallSpeedLanding;
    WSmax(end+1)  = obj.stallSpeedConstraint(V,CLmax);
    WSmax(end) = WSmax(end) * (MTOM/MLM);
    labels{end+1} = ['V_{S_{L}} = ' num2str(V) ', C_{L_{max}} = ' num2str(CLmax)];
end

if isfield(obj.Requirements, 'StallSpeedTakeOff')
    CLmax = obj.InputData.CLmaxTakeOff;
    V = obj.Requirements.StallSpeedTakeOff;
    WSmax(end+1) = obj.stallSpeedConstraint(V,CLmax);
    labels{end+1} = ['V_{S_{TO}} = ' num2str(V) ', C_{L_{max}} = ' num2str(CLmax)];
end

if isfield(obj.Requirements, 'StallSpeedClean')
    CLmax = obj.InputData.CLmaxClean;
    V = obj.Requirements.StallSpeedClean;
    WSmax(end+1) = obj.stallSpeedConstraint(V,CLmax);
    labels{end+1} = ['V_{S_{clean}} = ' num2str(V) ', C_{L_{max}} = ' num2str(CLmax)];
end

% In some cases wings are too small too carry the required amount of fuel,
% so the DesignConvergence module can add a constraint to limit wingloading
% (and thus resulting in larger wings)
if obj.Requirements.FuelTankVolumeConstraint > 1
    ScalingFactor = obj.Requirements.FuelTankVolumeConstraint;
    minWSmax = min(WSmax);
    WSmax(end+1) = minWSmax / ScalingFactor;
    labels{end+1} = 'Fuel Tank Volume';
end

%% Constraints dependent on W/S. Only used for plotting purposes.
% To be actually considered for selection of design point, these
% constraints will have to be present in constraintFunction() in this file.

% Upper WingLoading Limits varying with WingLoading:
WSmaxlim = 1.5*max(WSmax);
WSminlim = obj.Controller.getSetting('plotWSmin');
WSstep   = obj.Controller.getSetting('plotWSstep');
WS       = WSminlim:WSstep:WSmaxlim;

WPmax = []; WPlim_minWS = []; WPlim_maxWS = [];

[WPmax(end+1,:), labels{end+1}] = takeOffDistanceConstraint(obj,WS);
WPlim_minWS(end+1) = takeOffDistanceConstraint(obj,max(WSmin));
WPlim_maxWS(end+1) = takeOffDistanceConstraint(obj,min(WSmax));

[WPmax(end+1,:), labels{end+1}] = cruiseSpeedConstraint(obj,WS);
WPlim_minWS(end+1) = cruiseSpeedConstraint(obj,max(WSmin));
WPlim_maxWS(end+1) = cruiseSpeedConstraint(obj,min(WSmax));

% [WPmax(end+1,:), labels{end+1}] = maxCruiseSpeedConstraint(obj,WS);
% WPlim_minWS(end+1) = maxCruiseSpeedConstraint(obj,max(WSmin));
% WPlim_maxWS(end+1) = maxCruiseSpeedConstraint(obj,min(WSmax));

if strcmpi(obj.Requirements.AirworthinessRegulations, 'FAR-25')
    [WPmax(end+1,:), labels{end+1}] = initialClimbConstraint(obj,WS);
    WPlim_minWS(end+1) = initialClimbConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = initialClimbConstraint(obj,min(WSmax));

    [WPmax(end+1,:), labels{end+1}] = balkedLandingConstraintAEO(obj,WS);
    WPlim_minWS(end+1) = balkedLandingConstraintAEO(obj,max(WSmin));
    WPlim_maxWS(end+1) = balkedLandingConstraintAEO(obj,min(WSmax));

    [WPmax(end+1,:), labels{end+1}] = transitionClimbConstraint(obj,WS);
    WPlim_minWS(end+1) = transitionClimbConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = transitionClimbConstraint(obj,min(WSmax));

    [WPmax(end+1,:), labels{end+1}] = secondSegmentClimbConstraint(obj,WS);
    WPlim_minWS(end+1) = secondSegmentClimbConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = secondSegmentClimbConstraint(obj,min(WSmax));

    [WPmax(end+1,:), labels{end+1}] = enRouteClimbConstraint(obj,WS);
    WPlim_minWS(end+1) = enRouteClimbConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = enRouteClimbConstraint(obj,min(WSmax));
    
    [WPmax(end+1,:), labels{end+1}] = balkedLandingConstraintOEI(obj,WS);
    WPlim_minWS(end+1) = balkedLandingConstraintOEI(obj,max(WSmin));
    WPlim_maxWS(end+1) = balkedLandingConstraintOEI(obj,min(WSmax));
end

if isfield(obj.Requirements, 'TimeToClimb')
    [WPmax(end+1,:), labels{end+1}] = timeToClimbConstraint(obj,WS);
    WPlim_minWS(end+1) = timeToClimbConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = timeToClimbConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'TurnRate')
    [WPmax(end+1,:), labels{end+1}] = turnRateConstraint(obj,WS);
    WPlim_minWS(end+1) = turnRateConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = turnRateConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'MaxLoadFactor')
    [WPmax(end+1,:), labels{end+1}] = maxLoadFactorConstraint(obj,WS);
    WPlim_minWS(end+1) = maxLoadFactorConstraint(obj,max(WSmin));
    WPlim_maxWS(end+1) = maxLoadFactorConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'RateOfClimb')
    ATM = obj.Requirements.RateOfClimb.ATM;
    RoC = obj.Requirements.RateOfClimb.RateOfClimb;
    [WPmax(end+1,:), labels{end+1}] = rateOfClimbConstraint(obj,WS,RoC,ATM);
    WPlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),RoC,ATM);
    WPlim_maxWS(end+1) = rateOfClimbConstraint(obj.min(WSmax),RoC,ATM);
end

if isfield(obj.Requirements, 'ServiceCeiling')
    ATM = obj.Requirements.ServiceCeiling.ATM;
    RoC = obj.Requirements.ServiceCeiling.ClimbRate;
    [WPmax(end+1,:), labels{end+1}] = rateOfClimbConstraint(obj,WS,RoC,ATM);
    WPlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),RoC,ATM);
    WPlim_maxWS(end+1) = rateOfClimbConstraint(obj.min(WSmax),RoC,ATM);
end

if isfield(obj.Requirements, 'AbsoluteCeiling')
    ATM = obj.Requirements.AbsoluteCeiling.ATM;
    [WPmax(end+1,:), labels{end+1}] = rateOfClimbConstraint(obj,WS,0,ATM);
    WPlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),0,ATM);
    WPlim_maxWS(end+1) = rateOfClimbConstraint(obj.min(WSmax),0,ATM);
end

%% Selection of Design Point

ConstraintFunction = @(x) constraintFunction(obj,x);
ObjectiveFunction  = @(x) -x(2)-x(1);

LowerBound = [max(WSmin), 0];
UpperBound = [min(WSmax), 1e99];

options = optimset('Algorithm','active-set','Display','off');
X = fmincon( ObjectiveFunction, [0 0], [], [], [], [], LowerBound, UpperBound, ConstraintFunction, options);

WingLoading  = X(1);
PowerLoading = X(2);

% Power per engine
Wto = obj.WeightResults.HarmonicMission.MTOM * obj.InputData.TakeOffATM.Gravity;
EnginePower = Wto / PowerLoading / obj.InputData.EngineCount;

TotalPower = EnginePower * obj.InputData.EngineCount;
TotalWingArea = Wto / WingLoading;

labels{end+1} = 'Design Point';

%% Find Comparable Aircraft

db      = obj.Controller.getModuleHandle('Database');
NoRefAC = obj.Controller.getSetting('NumberReferenceAC');
ShowRefNames = obj.Controller.getSetting('ShowReferenceACNames');

dbAC    = db.getReferenceAircraft('ShortName');
dbMTOM  = db.getReferenceAircraft('MTOM');
dbWS    = db.getReferenceAircraft('WingLoadingTO');
dbWP    = db.getReferenceAircraft('PowerLoadingTO');

diff  = abs(dbMTOM - obj.WeightResults.HarmonicMission.MTOM);
data  = [diff dbWS dbWP (1:1:length(dbAC))'];
data  = sortrows(data);
refWS = data(1:NoRefAC, 2);
refWP = data(1:NoRefAC, 3);

refAC = cell(NoRefAC,1);
refACno = cell(NoRefAC,1);
for i=1:NoRefAC
    refAC{i} = dbAC{data(i,4)};
    refACno{i} = ['-' num2str(i)];
end

labels{end+1} = 'Reference Aircraft';

%% Define design space to be 'filled' in plot

steps = ceil(min(WSmax - WSminlim) / WSstep) - ceil(max(WSmin - WSminlim) / WSstep) + 4;

[FillX, FillY] = deal(zeros(steps,1));
FillX(1)       = max(WSminPlot);
FillY(1)       = 0;
FillX(2)       = FillX(1);
FillY(2)       = min(WPlim_minWS);
FillX(end)     = min(WSmax);
FillY(end)     = 0;
FillX(end-1)   = FillX(end);
FillY(end-1)   = min(WPlim_maxWS);

WSindex = ceil(max(WSminPlot - WSminlim)/WSstep); 
for i=1:(steps-4)
    FillX(i+2) = WS(WSindex);
    FillY(i+2) = min(WPmax(:,WSindex));
    WSindex = WSindex + 1;
end

%% Plot

h = obj.Controller.getFigure(2);
clf
set(h,'Name','Design point diagram');
hold on
fill(FillX, FillY, 'g');
g = plot([WSminPlot; WSminPlot], [zeros(size(WSminPlot)); ones(size(WSminPlot))], '-.',...
    [WSmax; WSmax], [zeros(size(WSmax)); ones(size(WSmax))], '-.',...
    WS, WPmax(1:2,:), '--',... % Give take-off constraint and cruise constraint a different line
    WS, WPmax(3:end,:),...
    WingLoading, PowerLoading, '*r', ...
    refWS, refWP, '.k');
if ShowRefNames
    text(refWS,refWP,refACno);
    uitable(h ,'ColumnName', 'Aircraft', 'ColumnFormat', {'char'}, ...
        'Data', refAC, 'Units', 'normalize', 'Position', [0.13 0.45 0.13 0.48]);
end
hold off
legend(labels, 'Location', 'EastOutside')
xlabel('Take-off Wing Loading (W/S) [N/m^2]')
ylabel('Take-off Power Loading (W/P) [N/W]')
xlim([0 WSmaxlim])
ylim([0 0.25])
p = get(h, 'Position');
p(3) = p(4)*2.1;
set(h, 'Position',p);
set(g, 'LineWidth', 1.5);

%% Write Results

obj.Results.WS = WingLoading;
obj.Results.WP = PowerLoading;
obj.Results.TotalWingArea = TotalWingArea;
obj.Results.TotalPower = TotalPower;

% obj.InputData.EnginePower = EnginePower;

% Save Plot
PlotTool.addPlot(h, 'WingLoading Diagram', class(obj));

for i=1:obj.InputData.EngineCount
    obj.InputData.Engines{i}.Power = EnginePower;
end

end

function [c,ceq] = constraintFunction(obj,x)

WingLoading = x(1);
PowerLoading = x(2);

%% Constraints

PowerLoadingLim = [];
PowerLoadingLim(end+1) = cruiseSpeedConstraint(obj,WingLoading);
% PowerLoadingLim(end+1) = maxCruiseSpeedConstraint(obj,WingLoading);
PowerLoadingLim(end+1) = takeOffDistanceConstraint(obj,WingLoading);

if strcmpi(obj.Requirements.AirworthinessRegulations, 'FAR-25')
    PowerLoadingLim(end+1) = initialClimbConstraint(obj,WingLoading);
    PowerLoadingLim(end+1) = secondSegmentClimbConstraint(obj,WingLoading);
    PowerLoadingLim(end+1) = transitionClimbConstraint(obj,WingLoading);
    PowerLoadingLim(end+1) = enRouteClimbConstraint(obj,WingLoading);
    PowerLoadingLim(end+1) = balkedLandingConstraintAEO(obj,WingLoading);
    PowerLoadingLim(end+1) = balkedLandingConstraintOEI(obj,WingLoading);
end

if isfield(obj.Requirements, 'TimeToClimb')
    PowerLoadingLim(end+1) = timeToClimbConstraint(obj, WingLoading);
end

if isfield(obj.Requirements, 'TurnRate')
    PowerLoadingLim(end+1) = turnRateConstraint(obj,WingLoading);
end

if isfield(obj.Requirements, 'MaxLoadFactor')
    PowerLoadingLim(end+1) = maxLoadFactorConstraint(obj,WingLoading);
end

if isfield(obj.Requirements, 'RateOfClimb')
    ATM = obj.Requirements.RateOfClimb.ATM;
    RoC = obj.Requirements.RateOfClimb.RateOfClimb;
    PowerLoadingLim(end+1) = rateOfClimbConstraint(obj,WingLoading,RoC,ATM);
end

if isfield(obj.Requirements, 'ServiceCeiling')
    ATM = obj.Requirements.ServiceCeiling.ATM;
    RoC = obj.Requirements.ServiceCeiling.ClimbRate;
    PowerLoadingLim(end+1) = rateOfClimbConstraint(obj,WingLoading,RoC,ATM);
end

if isfield(obj.Requirements, 'AbsoluteCeiling')
    ATM = obj.Requirements.AbsoluteCeiling.ATM;
    PowerLoadingLim(end+1) = rateOfClimbConstraint(obj,WingLoading,0,ATM);
end

c = PowerLoading - PowerLoadingLim;
ceq = [];

end

function [PowerLoading, varargout] = takeOffDistanceConstraint(obj,WingLoading)
% Function to calculate the required Power Loading to comply with given
% reqruirements on Take-oof distance, for a given Wing Loading.
% 
% Methods are taken from Roskam, Vol I, Chapter 3.

TakeOffDistance          = obj.Requirements.TakeOffDistance;
TakeOffDistance_ft       = m2ft(TakeOffDistance);
WingLoading_psf          = pa2psf(WingLoading);
AirworthinessRegulations = obj.Requirements.AirworthinessRegulations;
CLmaxTakeOff             = obj.InputData.CLmaxTakeOff;
SeaATM                   = obj.InputData.SeaATM;
ATM                      = obj.InputData.TakeOffATM;
sigma                    = ATM.Density / SeaATM.Density;

switch AirworthinessRegulations
    case 'FAR-25'
        TOP25 = TakeOffDistance_ft / 37.5;
        ThrustLoading = WingLoading_psf ./ (sigma * CLmaxTakeOff * TOP25); 
        PowerLoading = 2.9 ./ (ThrustLoading);
    case 'FAR-23'
        % Rewrite eq.(3.6) from Roskam using ABC formula.
        TOP23 = (-8.134 + sqrt(8.134^2 + 4*0.0149*TakeOffDistance_ft)) / (2*0.0149);
        PowerLoading = TOP23 * sigma * CLmaxTakeOff / WingLoading_psf;      % Powerloading in [lb/hp]
end

% Convert W/P from [lb/hp] to [N/W]
PowerLoading = 0.005965163 * PowerLoading;

% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

if nargout == 2
    varargout{1} = ['s_{TO} = ' num2str(TakeOffDistance) ' m'];
end

end

function [PowerLoading, varargout] = cruiseSpeedConstraint(obj,WingLoading)
% Function to calculate the required Power Loading for an aircraft to
% comply with cruise speed requirements.
% Methods used in this function are from Roskam (Vol I, Chapter 3.6) and
% adapted for use with cambered wings.
q = 0.5 * obj.InputData.CruiseATM.Density * obj.Aircraft.Requirements.CruiseSpeed^2;
CruisePropEff = obj.InputData.CruisePropEff;        % Propulsion efficiency

if strcmp(obj.InputData.DragMethod,'Empirical')
    WingLoading = WingLoading * obj.InputData.CruiseReqMTOM;

    A     = obj.InputData.WingAspectRatio;
    e     = obj.InputData.SpanEfficiency;
    k     = 1 / (pi * A * e);
    CLmin = obj.InputData.CLmin;
    
    % If M > 0.5 increase CD0, correct for compressibility effects
    if obj.Aircraft.Requirements.CruiseMach < 0.5
        CDmin = obj.InputData.CDmin;
    else
        CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_Compressibility;
    end
    
    V = obj.Aircraft.Requirements.CruiseSpeed;
    q = 0.5 * obj.InputData.CruiseATM.Density * V^2 ;
    
    PowerLoading = zeros(size(WingLoading));
    for i=1:length(WingLoading)
        PowerLoading(i) = CruisePropEff * 1/((CDmin * q * V / WingLoading(i)) + (k * WingLoading(i) * V / q) ...
            - (2 * k * CLmin * V) + (k * CLmin^2 * q * V / WingLoading(i)));
    end
else
    % use the analytical drag polar from DragModule
    MTOM = obj.WeightResults.HarmonicMission.MTOM;
    MissionFM = obj.WeightResults.HarmonicMission.FFMission*MTOM;
    CruiseMass = sqrt(MTOM*(MTOM-MissionFM));
    
    WingLoadingActual = WingLoading .* (CruiseMass/MTOM);
    
    CLcruise = WingLoadingActual./q;
    
    CDcruise = obj.InputData.DragModuleHandle.DragPolarClean(CLcruise);
    
    PowerLoading = WingLoadingActual./(CDcruise*q*obj.Aircraft.Requirements.CruiseSpeed);
    
end
% Power Setting
CruisePowerSetting = obj.Controller.getSetting('DefaultCruisePowerSetting');
PowerLoading       = PowerLoading .* CruisePowerSetting;

%  Convert to (W/P) at sea level:
PowerLoading = PowerLoading / convertPowerToSeaLevel(1, obj.InputData.CruiseATM.Altitude);

PowerLoading = PowerLoading / obj.InputData.CruiseReqMTOM;

if nargout == 2
    varargout{1} = ['M_{cr} = ' num2str(obj.Aircraft.Requirements.CruiseMach)];
end
    
end

function [PowerLoading, varargout] = maxCruiseSpeedConstraint(obj,WingLoading)
% Function to calculate the required Power Loading for an aircraft to
% comply with max cruise speed requirements.
% Methods used in this function are from Roskam (Vol I, Chapter 3.6) and
% adapted for use with cambered wings.

WingLoading = WingLoading * obj.InputData.CruiseReqMTOM;

CruisePropEff = obj.InputData.CruisePropEff;        % Propulsion efficiency

A     = obj.InputData.WingAspectRatio;
e     = obj.InputData.SpanEfficiency;
k     = 1 / (pi * A * e);
CLmin = obj.InputData.CLmin;

% If M > 0.5 increase CD0, correct for compressibility effects
if obj.Aircraft.Requirements.CruiseMach < 0.5
    CDmin = obj.InputData.CDmin;
else
    CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_Compressibility;
end

[~,a] = atmosisa(obj.Aircraft.Requirements.CruiseMaxMachAltitude);
V = obj.Aircraft.Requirements.CruiseMaxMach*a;
[~,~,~,rho] = atmosisa(obj.Aircraft.Requirements.CruiseMaxMachAltitude);

%V = obj.Aircraft.Requirements.CruiseSpeedMax;
q = 0.5 * rho * V^2 ;

PowerLoading = zeros(size(WingLoading));
for i=1:length(WingLoading)
    PowerLoading(i) = CruisePropEff * 1/((CDmin * q * V / WingLoading(i)) + (k * WingLoading(i) * V / q) ...
        - (2 * k * CLmin * V) + (k * CLmin^2 * q * V / WingLoading(i)));
end

%  Convert to (W/P) at sea level:
PowerLoading = PowerLoading / convertPowerToSeaLevel(1, obj.Aircraft.Requirements.CruiseMaxMachAltitude);

PowerLoading = PowerLoading / obj.InputData.CruiseReqMTOM;

if nargout == 2
    varargout{1} = ['M_{cr_{max}} = ' num2str(obj.Aircraft.Requirements.CruiseMaxMach)];
end
    
end

function [PowerLoading, varargout] = initialClimbConstraint(obj,WingLoading)
% Function to calculate the max. allowed PowerLoading for an aircraft
% during the initial climb segment, with one engine inoperative. FAR 25.111c
% 
% Configuration:
%       - One Engine Inoperative
%       - Gear up
%       - Take-off flaps
%       - Take-off thrust on remainging engines
%       - V = V2 = 1.2*V_s_TO
%       - @ MTOM
%       - In ground effect (neglected in this function)
% 
% Methods based on Roskam, Vol.1 Chapter 3.4

CGR_req = obj.Requirements.ClimbGrad_Init_OEI;      % Required Climb Gradient
ATM     = obj.InputData.TakeOffATM; 
rho     = ATM.Density;

EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  

     % Propulsion efficiency

CL      = obj.InputData.CLmaxTakeOff / (1.2^2);
CDmin   = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps;
CLmin   = obj.InputData.CLmin;
e       = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;
A       = obj.InputData.WingAspectRatio;
k       = 1 / (pi * A * e);
CD      = CDmin + k * (CL - CLmin)^2;


%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoading)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoading / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoading * 2 / rho * CD^2 / CL^3));

% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;      

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.111c} = ' num2str(CGR_req*100) '%'];
end

end

function [PowerLoading, varargout] = secondSegmentClimbConstraint(obj,WingLoading)
% Function to calculate the max. allowed Power Loading during the second
% segment climb, with one engine inoperative. FAR 25.121b
% 
% Configuration:
%       - One engine inoperative
%       - Gear up
%       - Take-off flaps
%       - Take-off thrust on remaining engines
%       - V = V2 = 1.2*V_s_TO
%       - @ MTOM
%       - Out of ground effect
% 
% Methods based on Roskam, Vol.1 Chapter 3.4

CGR_req = obj.Requirements.ClimbGrad_SecSegm_OEI;   % Required Climb Gradient
ATM     = obj.InputData.TakeOffATM;
rho     = ATM.Density;

EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  

CL    = obj.InputData.CLmaxTakeOff / (1.2^2);     % V = 1.2*Vs
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;
A     = obj.InputData.WingAspectRatio;
k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin)^2;



%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoading)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoading / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoading * 2 / rho * CD^2 / CL^3));



% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;     

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121b} = ' num2str(CGR_req*100) '%'];
end

end

function [PowerLoading, varargout] = transitionClimbConstraint(obj,WingLoading)
% Functin to calculate the max allowed Power Loading during the transition
% climb phase, with one engine inoperative. FAR 25.121a
% 
% Configuration:
%       - One engine inoperative
%       - Gear down
%       - Take-off flaps
%       - Take-off thrust on remaining engines
%       - V = V_lof - V_2
%       - @ MTOM
%       - In ground effect (neglected in this function)
% 
% Methods based on Roskam, Vol.1 Chapter 3.4

CGR_req = obj.Requirements.ClimbGrad_Trans_OEI;     % Required Climb Gradient
ATM     = obj.InputData.TakeOffATM;
rho     = ATM.Density;

EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  

CL    = obj.InputData.CLmaxTakeOff / (1.2^2);       % V = V2 = 1.2*V_s
CLmin = obj.InputData.CLmin;
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps ...
    + obj.InputData.CD0increment_LandingGear;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;
A     = obj.InputData.WingAspectRatio;
k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin).^2;



%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoading)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoading / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoading * 2 / rho * CD^2 / CL^3));


% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;     

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121a} = ' num2str(CGR_req*100) '%'];
end

end

function [PowerLoading, varargout] = enRouteClimbConstraint(obj,WingLoading)
% Calculates the required W/P ratio to meet the en-route Required Climb
% Gradient with One Engine inoperative. FAR 25.121c
% 
% Configuration:
%   - One engine inoperative
%   - Flaps retracted
%   - Landing gear retracted
%   - Remaining engines @ max. continuous thrust
%   - @ MTOM
%   - V = 1.25*V_s
% 
% Methods used in this function are from Roskam (p1, Ch.3)

CGR_req     = obj.Requirements.ClimbGrad_EnRoute_OEI;   % Required Climb Gradient
ATM         = obj.InputData.TakeOffATM;
rho         = ATM.Density;
EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  
MaxContPowerSetting = obj.InputData.MaxContPowerSetting;
    
CL     = obj.InputData.CLmaxClean / (1.25^2);
CDmin  = obj.InputData.CDmin;
CLmin  = obj.InputData.CLmin;
e      = obj.InputData.SpanEfficiency;
A      = obj.InputData.WingAspectRatio;
k      = 1 / (pi * A * e);
CD     = CDmin + k * (CL - CLmin)^2;



%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoading)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoading / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoading * 2 / rho * CD^2 / CL^3));


% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

% Correction for tempertature (+50 deg Fahrenheit compared to ISA) and
% difference Max cont. thrust / Max T-O thrust. Assumed to be equal to TurboFan corrections.
%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;     
PowerLoading = PowerLoading * MaxContPowerSetting;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121c} = ' num2str(CGR_req*100) '%'];
end

end

function [PowerLoading, varargout] = balkedLandingConstraintOEI(obj,WingLoading)
% Calculates the allowed W/P ratio to meet the Required Climb Gradient
% during a balked landing, with one engine inoperative. (FAR 25.121d)
% 
% Configuration:
%   - One engine inoperative
%   - Gear retracted
%   - Approach flaps
%   - Take-ff thrust on remaining engines
%   - V <= 1.4 * V_SA (V_SA = Stall speed during approach)
%   - V_SA <= 1.1 * V_SL (V_SL = Stall speed during landing)    
% 
% Methods used in this function are from Roskam (p1, Ch.3)

WingLoadingActual = WingLoading * obj.WeightResults.HarmonicMission.MLM / obj.WeightResults.HarmonicMission.MTOM;
CGR_req     = obj.Requirements.ClimbGrad_BalkedLanding_OEI;
ATM         = obj.InputData.TakeOffATM;
rho         = ATM.Density;
EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  

% CD0, e during approach assumed to be halfway between landing / takeoff
CDmin = obj.InputData.CDmin + (obj.InputData.CD0increment_LandingFlaps + obj.InputData.CD0increment_TakeOffFlaps) /2;
e     = obj.InputData.SpanEfficiency ... 
    + (obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps + obj.InputData.SpanEfficiencyIncrement_LandingFlaps) / 2;
A     = obj.InputData.WingAspectRatio;
k     = 1 / (pi * A * e);
CLmin = obj.InputData.CLmin;
CLmaxLanding   = obj.InputData.CLmaxLanding;
CLmax_Approach = CLmaxLanding / (1.1^2) ;
CL             = CLmax_Approach / (1.4^2);
CD             = CDmin + k * (CL - CLmin)^2;



%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoadingActual)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoadingActual / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoadingActual * 2 / rho * CD^2 / CL^3));


% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

% Convert to MTOM:
PowerLoading = PowerLoading .* (obj.WeightResults.HarmonicMission.MTOM / obj.WeightResults.HarmonicMission.MLM);

%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;     

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121d} = ' num2str(CGR_req*100) ' %'];
end

end

function [PowerLoading, varargout] = balkedLandingConstraintAEO(obj,WingLoading)
% Calculates the allowed W/P ratio to meet the Required Climb Gradient
% during a balked landing with all engines operative. FAR 25.119.
% 
% Configuration:
%   - All Engines Operative
%   - Gear Down
%   - Landing Flaps
%   - Take-off thrust on all engines
%   - Max Design landing weight
%   - V = 1.3*V_SL
% 
% Methods used in this function are from Roskam (p1, Ch.3)

WingLoadingActual = WingLoading * obj.WeightResults.HarmonicMission.MLM / obj.WeightResults.HarmonicMission.MTOM;
CGR_req     = obj.Requirements.ClimbGrad_BalkedLanding_AEO;
ATM         = obj.InputData.TakeOffATM;
rho         = ATM.Density;
EngineCount = obj.InputData.EngineCount;    % # of engines
ClimbPropEff = obj.InputData.ClimbPropEff;  

CL    = obj.InputData.CLmaxLanding / (1.3^2);
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_LandingFlaps + obj.InputData.CD0increment_LandingGear;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_LandingFlaps;
A     = obj.InputData.WingAspectRatio;
k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin)^2;



%Comment MFM Hoogreef: Arne Slingerland was maximizing rate of climb,
%however, requirements are for climb gradient!
PowerLoading = ClimbPropEff./(sqrt(WingLoadingActual)*(CGR_req+(CD/CL))*sqrt((2/rho)*(1/CL)));

V       = sqrt(2 / rho * WingLoadingActual / CL);
RoC     = V * CGR_req;                              % Rate of Climb [m/s]     

% Calculate W/P (all engines operating)
%PowerLoading = ClimbPropEff ./ (RoC + sqrt(WingLoadingActual * 2 / rho * CD^2 / CL^3));


% Convert to SeaLevel (in case h ~= 0)
PowerLoading = PowerLoading / convertPowerToSeaLevel(1,ATM.Altitude);

% Convert to OEI case:
% PowerLoading = (EngineCount - 1) / EngineCount .* PowerLoading;

% Convert to MTOM:
PowerLoading = PowerLoading .* (obj.WeightResults.HarmonicMission.MTOM / obj.WeightResults.HarmonicMission.MLM);

%MFM powerloading diagram is at ISA!
% Correction for tempertature (+50 deg Fahrenheit compared to ISA). Assumed to be equal to TurboFan difference.
%  PowerLoading = PowerLoading * 0.8;     

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.119}  = ' num2str(CGR_req*100) ' %'];
end

end

function [PowerLoading, varargout] = rateOfClimbConstraint(obj,WingLoading,RateOfClimb, ATM)
% Calculates the required Power Loading (W/P) for a Rate of Climb
% requirement at given athmospheric conditions.

CDmin   = obj.InputData.CDmin;
CLmin   = obj.InputData.CLmin;
ClimbPropEff = obj.InputData.ClimbPropEff;  
rho     = ATM.Density;
e       = obj.InputData.SpanEfficiency;
A       = obj.InputData.WingAspectRatio;
k       = 1 / (pi * A * e);

% Calculate CL & CD for max rate of climb
CL = -CLmin + sqrt(4*CLmin^2 + 3*CDmin/k);
CD = CDmin + k*(CL - CLmin)^2;

% Calculate PowerLoading (at given altitude)
PowerLoadingAlt = ClimbPropEff ./ (RateOfClimb + sqrt(WingLoading * 2 / rho * CD^2 / CL^3));

% Convert to PowerLoading at SeaLevel
PowerLoading = PowerLoadingAlt / convertPowerToSeaLevel(1,ATM.Altitude);

if nargout == 2
    varargout{1} = ['c = ' num2str(RateOfClimb) ' m/s @ h = ' num2str(ATM.Altitude) ' m'];
end

end

% function [PowerLoading, varargout] = turnRateConstraint(obj,WingLoading)
% % Calculates the allowed W/P ratio during take-off for a given W/S ratio,
% % for a given Turn Rate requirement (at specified speed/altitude/mass)
% % 
% % Methods used in this function are from Roskam (p1, Ch.3)
% 
% TurnRate = obj.Requirements.TurnRate.TurnRate;
% Speed    = obj.Requirements.TurnRate.Speed;
% ATM      = obj.Requirements.TurnRate.ATM;
% Mass     = obj.Requirements.TurnRate.Mass;
% Mach     = Speed / ATM.SpeedOfSound;
% PropEff  = obj.InputData.PropEff;
% WingLoadingActual = WingLoading * Mass ./ obj.WeightResults.HarmonicMission.MTOM;
% 
% q   = 0.5 * ATM.Density * Speed^2;
% A   = obj.InputData.WingAspectRatio;
% e   = obj.InputData.SpanEfficiency;
% k   = 1 / (pi*A*e);
% CDmin = obj.InputData.CDmin;
% CLmin = obj.InputData.CLmin;
% 
% if Mach > 0.5
%     CDmin = CDmin + obj.InputData.CD0increment_Compressibility;
% end
% 
% LoadFactor = sqrt((Speed*TurnRate/ATM.Gravity)^2 + 1);
% 
% PowerLoadingAlt = PropEff / Speed * 1 ./ ( CDmin * q / WingLoadingActual ...
%     + k * LoadFactor^2 / q * WingLoadingActual - 2 * k * CLmin * LoadFactor ...
%     + k * CLmin^2 * q / WingLoadingActual);
% 
% % Convert to PowerLoading at SeaLevel
% PowerLoading = PowerLoadingAlt / convertPowerToSeaLevel(1,ATM.Altitude);
% 
% % Convert to PowerLoadin at MTOM
% PowerLoading = PowerLoading .* (obj.WeightResults.HarmonicMission.MTOM / Mass);
% 
% if nargout == 2
%     varargout{1} = ['Turnrate = ' num2str(TurnRate) ' rad/s @ h = ' num2str(ATM.Altitude) ' m, Mass = ' num2str(round(Mass/1000)) ' t'];
% end
% 
% end

function [PowerLoading, varargout] = timeToClimbConstraint(obj,WingLoading)
% Calculates the allowed W/P ratio for a given W/S ratio and time-to-climb
% requirement.
% 
% Methods used in this function are from Roskam (p1, Ch.3) 

Time     = obj.Requirements.TimeToClimb.Time; 
Altitude = obj.Requirements.TimeToClimb.Altitude;
h_abs    = obj.InputData.h_abs;

% Required Rate of Climb at Sea level.
RC0      = h_abs / Time * log((1 - Altitude / h_abs)^(-1));

PowerLoading = rateOfClimbConstraint(obj,WingLoading,RC0,obj.InputData.SeaATM);

if nargout == 2
    varargout{1} = ['t_{climb} = ' num2str(Time/60) ' min to h = ' num2str(Altitude) ' m'];
end

end

% function [PowerLoading, varargout] = maxLoadFactorConstraint(obj,WingLoading)
% % Calculates the allowed W/P ratio during take-off for a given W/S ratio
% % for a given max load factor requirement (at specified speed/altitude/mass)
% % 
% % Methods used in this function are from Roskam (p1, Ch.3)
% 
% LoadFactor = obj.Requirements.MaxLoadFactor.MaxLoadFactor;
% Speed      = obj.Requirements.MaxLoadFactor.Speed;
% ATM        = obj.Requirements.MaxLoadFactor.ATM;
% Mass       = obj.Requirements.MaxLoadFactor.Mass;
% Mach       = Speed / ATM.SpeedOfSound;
% PropEff    = obj.InputData.PropEff;
% q          = 0.5 * ATM.Density * Speed^2;
% A          = obj.InputData.WingAspectRatio;
% e          = obj.InputData.SpanEfficiency;
% k          = 1 / (pi*A*e);
% CDmin      = obj.InputData.CDmin;
% CLmin      = obj.InputData.CLmin;
% WingLoadingActual = WingLoading * Mass ./ obj.WeightResults.HarmonicMission.MTOM;
% 
% if Mach < 0.5
%     CDmin = CDmin + obj.InputData.CD0increment_Compressibility;
% end
% 
% PowerLoadingAlt = PropEff / Speed * 1 ./ ( CDmin * q / WingLoadingActual ...
%     + k * LoadFactor^2 / q * WingLoadingActual - 2 * k * CLmin * LoadFactor ...
%     + k * CLmin^2 * q / WingLoadingActual);
% 
% % Convert to PowerLoading at SeaLevel
% PowerLoading = PowerLoadingAlt / convertPowerToSeaLevel(1,ATM.Altitude);
% 
% % Convert to PowerLoadin at MTOM
% PowerLoading = PowerLoading .* (obj.WeightResults.HarmonicMission.MTOM / Mass);
% 
% if nargout == 2
%     varargout{1} = ['n_{limit} = ' num2str(LoadFactor) ' @ h = ' num2str(ATM.Altitude) ' m, Mass = ' num2str(round(Mass/1000)) ' t'];
% end
% 
% end
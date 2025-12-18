function turboFanConstraints(obj)
% Function to estimate the design point (Wingloading W/S and ThrustLoading
% T/W) and calculate the constraints following from different requirements. 
% Constraints and design point are plotted. This function is valid for
% Turbofan aircraft.
% 
% Written by: Arne Slingerland (2013)

%% Constraints (not varying with Wing Loading)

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
    WSmax(end) = WSmax(end) * (MTOM / MLM);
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

% % In some cases wings are too small too carry the required amount of fuel,
% % so the DesignConvergence module can add a constraint to limit wingloading
% % (and thus resulting in larger wings)
% if obj.Requirements.FuelTankVolumeConstraint > 1
%     ScalingFactor = obj.Requirements.FuelTankVolumeConstraint;
%     minWSmax = min(WSmax);
%     WSmax(end+1) = minWSmax / ScalingFactor;
%     labels{end+1} = 'Fuel Tank Volume';
% end

% Lower Thrustloading Limits FAR-25 (independent of W/S) 
if strcmpi(obj.Requirements.AirworthinessRegulations, 'FAR-25')
    [TWmin(1)    , labels{end+1}] = initialClimbConstraint(obj);
    [TWmin(end+1), labels{end+1}] = balkedLandingClimbConstraintAEO(obj);
    [TWmin(end+1), labels{end+1}] = transitionClimbConstraint(obj);
    [TWmin(end+1), labels{end+1}] = secondSegmentClimbConstraint(obj);
    [TWmin(end+1), labels{end+1}] = enRouteClimbConstraint(obj);
    [TWmin(end+1), labels{end+1}] = balkedLandingClimbConstraintOEI(obj);
end

%% Constraints dependent on W/S. Only used for plotting purposes.
% To be actually considered for selection of design point, these
% constraints will have to be present in constraintFunction() in this file.

[TWlim_minWS(1), TWlim_maxWS(1)] = deal(max(TWmin));        % Vector with value of limits @ max W/S and min W/S, to be used to properly fill design space

WSminlim = obj.Controller.getSetting('plotWSmin');
WSstep   = obj.Controller.getSetting('plotWSstep');
WSmaxlim = 1.5 * max(WSmax);
WS       = WSminlim:WSstep:WSmaxlim;

[TWConstraint(1,:), labels{end+1}] = takeOffDistanceConstraint(obj,WS);
TWlim_minWS(end+1) = takeOffDistanceConstraint(obj,max(WSmin));
TWlim_maxWS(end+1) = takeOffDistanceConstraint(obj,min(WSmax));

[TWConstraint(2,:), labels{end+1}] = cruiseSpeedConstraint(obj,WS);
TWlim_minWS(end+1) = cruiseSpeedConstraint(obj,max(WSmin));
TWlim_maxWS(end+1) = cruiseSpeedConstraint(obj,min(WSmax));

if isfield(obj.Requirements, 'TimeToClimb')
    [TWConstraint(end+1,:), labels{end+1}] = timeToClimbConstraint(obj,WS);
    TWlim_minWS(end+1) = timeToClimbConstraint(obj,max(WSmin));
    TWlim_maxWS(end+1) = timeToClimbConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'TurnRate')
    [TWConstraint(end+1,:), labels{end+1}] = turnRateConstraint(obj,WS);
    TWlim_minWS(end+1) = turnRateConstraint(obj,max(WSmin));
    TWlim_maxWS(end+1) = turnRateConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'MaxLoadFactor')
    [TWConstraint(end+1,:), labels{end+1}] = maxLoadFactorConstraint(obj,WS);
    TWlim_minWS(end+1) = maxLoadFactorConstraint(obj,max(WSmin));
    TWlim_maxWS(end+1) = maxLoadFactorConstraint(obj,min(WSmax));
end

if isfield(obj.Requirements, 'RateOfClimb')
    ATM = obj.Requirements.RateOfClimb.ATM;
    RoC = obj.Requirements.RateOfClimb.RateOfClimb;
    [TWConstraint(end+1,:), labels{end+1}] = rateOfClimbConstraint(obj,WS,RoC,ATM);
    TWlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),RoC,ATM);
    TWlim_maxWS(end+1) = rateOfClimbConstraint(obj,min(WSmax),RoC,ATM);
end

if isfield(obj.Requirements, 'ServiceCeiling')
    ATM = obj.Requirements.ServiceCeiling.ATM;
    RoC = obj.Requirements.ServiceCeiling.ClimbRate;
    TWConstraint(end+1,:) = rateOfClimbConstraint(obj,WS,RoC,ATM);
    labels{end+1} = ['h_{service} = ' num2str(ATM.Altitude) ' m'];
    TWlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),RoC,ATM);
    TWlim_maxWS(end+1) = rateOfClimbConstraint(obj,min(WSmax),RoC,ATM);
end

if isfield(obj.Requirements, 'AbsoluteCeiling')
    ATM = obj.Requirements.AbsoluteCeiling.ATM;
    TWConstraint(end+1,:) = rateOfClimbConstraint(obj,WS,0,ATM);
    labels{end+1} = ['h_{absolute} = ' num2str(ATM.Altitude) ' m'];
    TWlim_minWS(end+1) = rateOfClimbConstraint(obj,max(WSmin),0,ATM);
    TWlim_maxWS(end+1) = rateOfClimbConstraint(obj,min(WSmax),0,ATM);
end

%% Selection of Design Point

ConstraintFunction = @(x) constraintFunction(obj,x);
ObjectiveFunction  = @(x) x(2)-x(1);

LowerBound = [max(WSmin), max(TWmin)];
UpperBound = [min(WSmax), 1e99];

options = optimset('Algorithm','active-set','Display','off');
X = fmincon( ObjectiveFunction, [0 0], [], [], [], [], LowerBound, UpperBound, ConstraintFunction, options);
WingLoading   = X(1);
ThrustLoading = X(2);

labels{end+1} = 'Design Point';

%% Find comparable aircraft

db     = obj.Controller.getModuleHandle('Database');
dbAC   = db.getReferenceAircraft('ShortName');
dbMTOM = db.getReferenceAircraft('MTOM');
dbWS   = db.getReferenceAircraft('WingLoadingTO');
dbTW   = db.getReferenceAircraft('ThrustLoadingTO');

diff = abs(dbMTOM - obj.WeightResults.HarmonicMission.MTOM);

data = [diff dbWS dbTW (1:1:length(dbAC))'];
data = sortrows(data);

NoRefAC = obj.Controller.getSetting('NumberReferenceAC');
ShowRefNames = obj.Controller.getSetting('ShowReferenceACNames');

refWS = data(1:NoRefAC,2);
refTW = data(1:NoRefAC,3);
refAC = cell(NoRefAC,1);
refACno = cell(NoRefAC,1);
for i=1:NoRefAC
    refAC{i} = dbAC{data(i,4)};
    refACno{i} = ['-' num2str(i)];
end

labels{end+1} = 'Reference Aircraft';

%% Define design space to be 'filled' in plot

steps = ceil(min(WSmax - WSminlim) / WSstep) - ceil(max(WSmin - WSminlim) / WSstep) + 4;

[FillX, FillY]  = deal(zeros(steps,1));
FillX(1)        = max(WSminPlot);
FillY(1)        = 0.6;
FillX(2)        = FillX(1);
FillY(2)        = max(TWlim_minWS);
FillX(end)      = min(WSmax);
FillY(end)      = 0.6;
FillX(end-1)    = FillX(end);
FillY(end-1)    = max(TWlim_maxWS);

WSindex = ceil(max(WSminPlot - WSminlim)/WSstep); 
for i=1:(steps-4)
    FillX(i+2) = WS(WSindex);
    FillY(i+2) = max( max(TWmin), max(TWConstraint(:,WSindex)));
    WSindex = WSindex + 1;
end

%% Plot

h = obj.Controller.getFigure(2);
set(h,'Name','Design point diagram');
clf
hold on
fill(FillX,FillY,'g');
g = plot([WSminPlot ; WSminPlot],[zeros(size(WSminPlot)) ; ones(size(WSminPlot))],'-.',...
    [WSmax ; WSmax],[zeros(size(WSmax)) ; ones(size(WSmax))],'-.',...
    [0 ; WSmaxlim], [TWmin ; TWmin],':',...
    WS,TWConstraint,...
    WingLoading,ThrustLoading,'r*',...
    refWS,refTW,'.k');
if ShowRefNames
    text(refWS,refTW,refACno);
    uitable(h ,'ColumnName', 'Aircraft', 'ColumnFormat', {'char'}, ...
        'Data', refAC, 'Units', 'normalize', 'Position', [0.13 0.45 0.13 0.48]);
end
hold off
legend(labels,'Location', 'EastOutside')
xlabel('Take-off Wing Loading (W/S) [N/m^2]')
ylabel('Take-off Thrust-to-Weight ratio (T/W) [-]')
ylim([0 0.6])
xlim([0 WSmaxlim])
p = get(h,'Position');
p(3) = p(4)*2.1;
set(h,'Position',p);
set(g,'LineWidth',1.5);
pause(0.001)

%% Calculate Thrust / Wing Area

% Thrust per engine
EngineThrust  = ThrustLoading * obj.WeightResults.HarmonicMission.MTOM * obj.InputData.TakeOffATM.Gravity ...
    / obj.InputData.EngineCount;

TotalStaticThrust = EngineThrust * obj.InputData.EngineCount;
TotalWingArea     = obj.WeightResults.HarmonicMission.MTOM * obj.InputData.TakeOffATM.Gravity / WingLoading;

%% Write Results

obj.Results.WS = WingLoading;
obj.Results.TW = ThrustLoading;
obj.Results.TotalWingArea = TotalWingArea;
obj.Results.TotalStaticThrust = TotalStaticThrust;

% obj.InputData.EngineThrust = EngineThrust;

PlotTool.addPlot(h,'WingLoading Diagram',class(obj));

for i=1:obj.InputData.EngineCount
    obj.InputData.Engines{i}.Thrust = EngineThrust;
end

end

function [c,ceq] = constraintFunction(obj,x)
% Constraint function for constraints vary with wing loading. T/W and W/S
% constraints which are constant are defined above.

WingLoading   = x(1);
ThrustLoading = x(2);

%% Constraints

ThrustLoading_Lim(1) = takeOffDistanceConstraint(obj,WingLoading);     % Take-off distance
ThrustLoading_Lim(2) = cruiseSpeedConstraint(obj,WingLoading);         % Cruise flight

if isfield(obj.Requirements, 'TimeToClimb')
    ThrustLoading_Lim(end+1) = timeToClimbConstraint(obj,WingLoading);
end

if isfield(obj.Requirements, 'TurnRate')
    ThrustLoading_Lim(end+1) = turnRateConstraint(obj,WingLoading);
end

if isfield(obj.Requirements, 'MaxLoadFactor')
    ThrustLoading_Lim(end+1) = maxLoadFactorConstraint(obj,WingLoading);
end

if isfield(obj.Requirements, 'RateOfClimb')
    ATM = obj.Requirements.RateOfClimb.ATM;
    RoC = obj.Requirements.RateOfClimb.RateOfClimb;
    ThrustLoading_Lim(end+1) = rateOfClimbConstraint(obj,WingLoading,RoC,ATM);
end

if isfield(obj.Requirements, 'ServiceCeiling')
    ATM = obj.Requirements.ServiceCeiling.ATM;
    RoC = obj.Requirements.ServiceCeiling.ClimbRate;
    ThrustLoading_Lim(end+1) = rateOfClimbConstraint(obj,WingLoading,RoC,ATM);
end

if isfield(obj.Requirements, 'AbsoluteCeiling')
    ATM = obj.Requirements.AbsoluteCeiling.ATM;
    ThrustLoading_Lim(end+1) = rateOfClimbConstraint(obj,WingLoading,0,ATM);
end

c    = ThrustLoading_Lim - ThrustLoading;
ceq  = [];

end

function [ThrustLoading, varargout] = takeOffDistanceConstraint(obj,WingLoading)
% Calculates the requireed ThrustLoading for a given take off distance and
% wing loading. Relation used follows from empirical data from existing
% aircraft (derived by Torenbeek, not in book)

% correction factor for non-planar wing (theoretical maximum span-eff factor)
switch obj.Aircraft.Type
    case 'Prandtl'
        fNonPlanar = 1.46;
    otherwise
        fNonPlanar = 1.00;
end

ThrustLoading = obj.InputData.TOfactor * sqrt( obj.InputData.EngineCount / (obj.InputData.EngineCount - 1) * WingLoading / ...
    (obj.InputData.WingAspectRatio * fNonPlanar * obj.InputData.TakeOffATM.Gravity * obj.InputData.TakeOffATM.Density * obj.Requirements.TakeOffDistance));


% Quick estimation of V2 = 1.2 * Vs_TO
V2 = 1.2 * sqrt(WingLoading * 2 / obj.InputData.TakeOffATM.Density / obj.InputData.CLmaxTakeOff);

for i=1:length(ThrustLoading)
    ThrustLoading(i) = staticThrustConversion(ThrustLoading(i),'Speed',V2(i),obj.InputData.TakeOffATM,obj.InputData.BypassRatio);
end

if nargout == 2
    varargout{1} = ['s_{TO} = ' num2str(obj.Requirements.TakeOffDistance) ' m'];
end

end

function [ThrustLoading, varargout] = cruiseSpeedConstraint(obj,WingLoading)
% Calculates the required ThrustLoading for an aircraft in cruise flight in
% order to meet its required cruise speed.
q = 0.5 * obj.InputData.CruiseATM.Density * obj.Aircraft.Requirements.CruiseSpeed^2 ;

if strcmp(obj.InputData.DragMethod,'Empirical')
    
    % Methods used in this function are from Roskam (Vol. 1, Chapter 3), and
    % adapted for use with the drag polar for a cambered wing.
       
    k = 1 / (pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency);
    WingLoadingActual = WingLoading .* obj.InputData.CruiseReqMTOM;
    
    CLmin = obj.InputData.CLmin;
    
    % When M > 0.5 increase CD0, correct for compressibility effects
    if obj.Aircraft.Requirements.CruiseMach < 0.5
        CDmin = obj.InputData.CDmin;
    else
        CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_Compressibility;
    end
    
    % ThrustLoading_Cruise = CD0 * q ./ WingLoading ...
    %     + WingLoading / (pi * obj.InputData.WingAspectRatio * obj.InputData.SpanEfficiency * q);
    
    ThrustLoading_Cruise = CDmin * q ./ WingLoadingActual  +  k * WingLoadingActual ./ q ...
        - 2 * k * CLmin  +  k * CLmin^2 * q ./ WingLoadingActual;
    
elseif strcmp(obj.InputData.DragMethod,'Analytical')
    % use the analytical drag polar from DragModule
    MTOM = obj.WeightResults.HarmonicMission.MTOM;
    MissionFM = obj.WeightResults.HarmonicMission.FFMission*MTOM;
    CruiseMass = sqrt(MTOM*(MTOM-MissionFM));

    WingLoadingActual = WingLoading .* (CruiseMass/MTOM);
   
    CLcruise = WingLoadingActual./q;
    
    CDcruise = obj.InputData.DragModuleHandle.DragPolarClean(CLcruise);
     
    ThrustLoading_Cruise = (CDcruise*q)./WingLoadingActual;
    
end 
    
    
for i=1:length(ThrustLoading_Cruise)
    ThrustLoading(i,1) = staticThrustConversion(ThrustLoading_Cruise(i),'Speed',obj.Aircraft.Requirements.CruiseSpeed, ...
        obj.InputData.CruiseATM,obj.InputData.BypassRatio); %#ok<AGROW>
end

ThrustLoading = ThrustLoading .* obj.InputData.CruiseReqMTOM;

if nargout == 2
    varargout{1} = ['M_{cr} = ' num2str(obj.Aircraft.Requirements.CruiseMach)];
end

end

function [ThrustLoading, varargout] = initialClimbConstraint(obj)
% Calculates the required ThrustLoading for an aircraft during the initial
% climb segment with One Engine Inoperative. Configuration: Gear up, t-o
% flaps, t-o thrust, @V2=1.2Vs_to, in ground effect. FAR 25.111c
% Methods used: Roskam, Vol.1 Chapter 3

CGR_req = obj.Requirements.ClimbGrad_Init_OEI;

CL    = obj.InputData.CLmaxTakeOff / (1.2^2);
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;

k     = 1 / (pi * obj.InputData.WingAspectRatio * e);

CD = CDmin + k * (CL - CLmin)^2;
LD  = CL/CD;

ThrustLoading = obj.InputData.EngineCount / ( obj.InputData.EngineCount - 1) * (1/LD + CGR_req);
ThrustLoading = ThrustLoading / 0.8;     % Correction for temperature (+50 deg Fahrenheit)

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75; 

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.111c} = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = secondSegmentClimbConstraint(obj)
% Calculates the required ThrustLoading for an aircraft during the second
% segment climb with One Engine Inoperative: T-O flaps, landing gear retracted, @V2=1.2*Vs_to, @MTOM,
% out of ground effect. FAR 25.121b
% 
% Methods used in this function are from Roskam (Vol. 1, Chapter 3).

CGR_req = obj.Requirements.ClimbGrad_SecSegm_OEI;

CL    = obj.InputData.CLmaxTakeOff / (1.2^2);     % V = 1.2*Vs
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;
k     = 1 / (pi * obj.InputData.WingAspectRatio * e);
CD    = CDmin + k * (CL - CLmin)^2;

LD = CL/CD;

ThrustLoading = obj.InputData.EngineCount / ( obj.InputData.EngineCount - 1) * (1/LD + CGR_req);
ThrustLoading = ThrustLoading / 0.8;     % Correction for temperature (+50 deg Fahrenheit)

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121b} = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = transitionClimbConstraint(obj)
% Calculates the required ThrustLoading for an aircraft during the
% transition segment climb with One Engine Inoperative: T-O flaps, Landing
% gear down, V=V_lof-V_2, @MTOM, in ground effect.
% Methods used in this function are from Roskam (Vol. 1, Chapter 3).

CGR_req = obj.Requirements.ClimbGrad_Trans_OEI;

% @V = V_LOF = 1.1*V_s
CL(1) = obj.InputData.CLmaxTakeOff / (1.1^2);

% V = V2 = 1.2*V_s
CL(2) = obj.InputData.CLmaxTakeOff / (1.2^2);

CLmin = obj.InputData.CLmin;
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_TakeOffFlaps ...
    + obj.InputData.CD0increment_LandingGear;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;

k     = 1 / (pi * obj.InputData.WingAspectRatio * e);
CD    = CDmin + k * (CL - CLmin).^2;

LD    = CL / CD;
ThrustLoading = obj.InputData.EngineCount / ( obj.InputData.EngineCount - 1) * (1/LD + CGR_req);
ThrustLoading = max(ThrustLoading) / 0.8;   % Select critical case, + Correction for temperature (+50 deg Fahrenheit)

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121a} = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = enRouteClimbConstraint(obj)
% Calculates the required T/W ratio to meet the en-route Required Climb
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

CGR_req = obj.Requirements.ClimbGrad_EnRoute_OEI;

CL  = obj.InputData.CLmaxClean / (1.25^2);
CDmin = obj.InputData.CDmin;
CLmin = obj.InputData.CLmin;
e   = obj.InputData.SpanEfficiency;
A   = obj.InputData.WingAspectRatio;
MaxContPowerSetting = obj.InputData.MaxContPowerSetting;

k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin)^2;

LD  = CL / CD;
ThrustLoading = obj.InputData.EngineCount / ( obj.InputData.EngineCount - 1) * (1/LD + CGR_req);

ThrustLoading = ThrustLoading / MaxContPowerSetting;        % Max Cont. Thrust -> Max T-O Thrust
ThrustLoading = ThrustLoading / 0.8;                        % Correction for temperature (+50 deg Fahrenheit)

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121c} = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = balkedLandingClimbConstraintAEO(obj)
% Calculates the required T/W ratio to meet the Required Climb Gradient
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

CGR_req = obj.Requirements.ClimbGrad_BalkedLanding_AEO;

CL    = obj.InputData.CLmaxLanding / (1.3^2);
CDmin = obj.InputData.CDmin + obj.InputData.CD0increment_LandingFlaps + obj.InputData.CD0increment_LandingGear;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency + obj.InputData.SpanEfficiencyIncrement_LandingFlaps;
A     = obj.InputData.WingAspectRatio;

k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin)^2;

LD  = CL / CD;      % L/D Ratio

TW_Landing = 1 / LD + CGR_req;
TW_TakeOff = TW_Landing * (obj.WeightResults.HarmonicMission.MLM / obj.WeightResults.HarmonicMission.MTOM);     % Max Landing Mass --> MTOM

ThrustLoading = TW_TakeOff / 0.8;       % Temperature Correction

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.119}  = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = balkedLandingClimbConstraintOEI(obj)
% Calculates the required T/W ratio to meet the Required Climb Gradient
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

CGR_req = obj.Requirements.ClimbGrad_BalkedLanding_OEI;

% CD0, e during approach assumed to be halfway between landing / takeoff
CDmin = obj.InputData.CDmin + (obj.InputData.CD0increment_LandingFlaps + obj.InputData.CD0increment_TakeOffFlaps) /2;
e     = obj.InputData.SpanEfficiency ... 
    + (obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps + obj.InputData.SpanEfficiencyIncrement_LandingFlaps) / 2;
A  = obj.InputData.WingAspectRatio;

CLmaxLanding = obj.InputData.CLmaxLanding;
CLmax_Approach = CLmaxLanding / (1.1^2) ;
CL = CLmax_Approach / (1.4^2);
CLmin = obj.InputData.CLmin;
k     = 1 / (pi * A * e);
CD    = CDmin + k * (CL - CLmin)^2;

LD = CL ./ CD;

TW_Landing = obj.InputData.EngineCount / ( obj.InputData.EngineCount - 1) .* (1./LD + CGR_req);
TW_TakeOff = TW_Landing .* (obj.WeightResults.HarmonicMission.MLM / obj.WeightResults.HarmonicMission.MTOM);     % Max Landing Mass --> MTOM

ThrustLoading = TW_TakeOff ./ 0.8;       % Temperature Correction

% Convert to Thrust at Sea level (in case h ~= 0)
ThrustLoading = ThrustLoading / (obj.InputData.TakeOffATM.Density / obj.InputData.SeaATM.Density)^0.75;

if nargout == 2
    varargout{1} = ['(c/V)_{FAR 25.121d} = ' num2str(CGR_req*100) ' %'];
end

end

function [ThrustLoading, varargout] = timeToClimbConstraint(obj,WingLoading)
% Calculates the required T/W ratio for a given W/S ratio and time-to-climb
% requirement.
% 
% Methods used in this function are from Roskam (p1, Ch.3) 

Time     = obj.Requirements.TimeToClimb.Time; 
Altitude = obj.Requirements.TimeToClimb.Altitude;

h_abs = obj.InputData.h_abs;


CDmin = obj.InputData.CDmin;
CLmin = obj.InputData.CLmin;

rho   = obj.InputData.SeaATM.Density;
e     = obj.InputData.SpanEfficiency;
A     = obj.InputData.WingAspectRatio;
LDmax = obj.InputData.LDmax;
k     = 1 / (pi*A*e);

RC0   = h_abs / Time * log((1 - Altitude / h_abs)^(-1));

% Calculate CL/V when L/D is maximized, and thus climb rate is maximized
CL = 1/k * sqrt(k*(CDmin + k * CLmin^2));
V  = sqrt(WingLoading * 2 / rho / CL);

ThrustLoading = RC0 ./ V  + 1/LDmax;

for i=1:length(ThrustLoading)
    ThrustLoading(i) = staticThrustConversion(ThrustLoading(i), 'Speed', V(i), ...
        obj.InputData.SeaATM, obj.InputData.BypassRatio);
end

if nargout == 2
   varargout{1} = ['t_{climb} = ' num2str(Time/60) ' min to h = ' num2str(Altitude) ' m'];
end

end

function [ThrustLoading, varargout] = rateOfClimbConstraint(obj,WingLoading,RateOfClimb,ATM)
% Calculates the required (T/W) for a given Rate of Climb requirement at a
% specified altitude

CDmin = obj.InputData.CDmin;
CLmin = obj.InputData.CLmin;
e     = obj.InputData.SpanEfficiency;
A     = obj.InputData.WingAspectRatio;
LDmax = obj.InputData.LDmax;

rho   = ATM.Density;
k     = 1 / (pi*A*e);

% Calculate CL/V when L/D is maximized, and thus climb rate is maximized
CL = 1/k * sqrt(k*(CDmin + k * CLmin^2));
V  = sqrt(WingLoading * 2 / rho / CL);

ThrustLoading = RateOfClimb ./ V + 1/LDmax;

for i=1:length(ThrustLoading)
    ThrustLoading(i) = staticThrustConversion(ThrustLoading(i), 'Speed', V(i), ...
        ATM, obj.InputData.BypassRatio);    
end

if nargout == 2
    varargout{1} = ['c = ' num2str(RateOfClimb) ' m/s @ h = ' num2str(ATM.Altitude) ' m'];
end

end

function [ThrustLoading, varargout] = turnRateConstraint(obj,WingLoading)
% Calculates the required T/W ratio during take-off for a given W/S ratio
% for a given Turn Rate requirement (at specified speed/altitude/mass)
% 
% Methods used in this function are from Roskam (p1, Ch.3)

TurnRate = obj.Requirements.TurnRate.TurnRate;
Speed    = obj.Requirements.TurnRate.Speed;
ATM      = obj.Requirements.TurnRate.ATM;
Mass     = obj.Requirements.TurnRate.Mass;
Mach     = Speed / ATM.SpeedOfSound;

% Convert WingLoading during Take-Off ==> actual mass
WingLoadingActual = WingLoading * Mass / obj.WeightResults.HarmonicMission.MTOM;

q   = 0.5 * ATM.Density * Speed^2;
A   = obj.InputData.WingAspectRatio;
e   = obj.InputData.SpanEfficiency;
k   = 1 / (pi*A*e);
CDmin = obj.InputData.CDmin;
CLmin = obj.InputData.CLmin;

if Mach > 0.5
    CDmin = CDmin + obj.InputData.CD0increment_Compressibility;
end

LoadFactor = sqrt((Speed*TurnRate/ATM.Gravity)^2 + 1);

ThrustLoadingActual = q * CDmin ./ WingLoadingActual  +  k * LoadFactor^2 / q .* WingLoadingActual ...
    - 2 * k * CLmin * LoadFactor  +  k * CLmin^2 ./ WingLoadingActual;

ThrustLoading = ThrustLoadingActual .* (Mass / obj.WeightResults.HarmonicMission.MTOM); % Actual mass -> MTOM


for i=1:length(ThrustLoading)
    ThrustLoading(i) = staticThrustConversion(ThrustLoading(i),'Speed', Speed, ...
        ATM, obj.InputData.BypassRatio);
end

if nargout == 2
    varargout{1} = ['Turnrate = ' num2str(TurnRate) ' rad/s @ h = ' num2str(ATM.Altitude) ' m, Mass = ' num2str(round(Mass/1000)) ' t'];
end

end
 
function [ThrustLoading, varargout] = maxLoadFactorConstraint(obj,WingLoading)
% Calculates the required T/W ratio during take-off for a given W/S ratio
% for a given max load factor requirement (at specified speed/altitude/mass)
% 
% Methods used in this function are from Roskam (p1, Ch.3)

LoadFactor = obj.Requirements.MaxLoadFactor.MaxLoadFactor;
Speed      = obj.Requirements.MaxLoadFactor.Speed;
ATM        = obj.Requirements.MaxLoadFactor.ATM;
Mass       = obj.Requirements.MaxLoadFactor.Mass;
Mach     = Speed / ATM.SpeedOfSound;

q   = 0.5 * ATM.Density * Speed^2;
A   = obj.InputData.WingAspectRatio;
e   = obj.InputData.SpanEfficiency;
CDmin = obj.InputData.CDmin; 
CLmin = obj.InputData.CLmin;
k   = 1 / (pi*A*e);

if Mach < 0.5
    CDmin = CDmin + obj.InputData.CD0increment_Compressibility;
end

% Convert WingLoading during Take-Off ==> actual mass
WingLoadingActual = WingLoading * Mass / obj.WeightResults.HarmonicMission.MTOM;

% Calculate required T/W
% ThrustLoadingActual = q * CD0 ./ WingLoadingActual + WingLoadingActual * LoadFactor^2 / (pi*A*e*q);
ThrustLoadingActual = q * CDmin ./ WingLoadingActual  +  k * LoadFactor^2 / q .* WingLoadingActual ...
    - 2 * k * CLmin * LoadFactor  +  k * CLmin^2 ./ WingLoadingActual;

ThrustLoading = ThrustLoadingActual .* (Mass / obj.WeightResults.HarmonicMission.MTOM); % Actual mass -> MTOM

for i=1:length(ThrustLoading)
    ThrustLoading(i) = staticThrustConversion(ThrustLoading(i), 'Speed', Speed, ...
        ATM, obj.InputData.BypassRatio);
end

if nargout == 2
    varargout{1} = ['n_{limit} = ' num2str(LoadFactor) ' @ h = ' num2str(ATM.Altitude) ' m, Mass = ' num2str(round(Mass/1000)) ' t'];
end

end

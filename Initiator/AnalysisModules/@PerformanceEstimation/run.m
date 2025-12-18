function run(obj)
%RUN Run method of the PerformanceEstimation module

%% Get data from other modules
cruiseATM = Atmosphere(obj.Aircraft.Requirements.Altitude);

weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
DM = obj.Controller.getModuleHandle('DragModule');
engineResults = obj.Controller.getModuleResults('EngineModel');
CLmaxResults = obj.Controller.getModuleResults('CleanCLmax');

% Cruise Speed Requirement
if isfield(obj.Aircraft.Requirements,'CruiseSpeed')
    cruiseSpeed = obj.Aircraft.Requirements.CruiseSpeed;
elseif isfield(obj.Aircraft.Requirements, 'CruiseMach')
    cruiseMach  = obj.Aircraft.Requirements.CruiseMach;
    cruiseSpeed = cruiseMach * cruiseATM.SpeedOfSound;
else
    error('Please specify CruiseSpeed or Mach')
end

%% Copy results from Drag Module (consistency with rest of Initiator, should be fixed)

obj.Results.CD0Cruise       = DM.DragPolarClean(0);
obj.Results.OswaldCruise    = DM.eCruise;
obj.Results.CD0TakeOff      = DM.DragPolarTakeoff(0);
obj.Results.OswaldTakeOff   = DM.eTakeOff;
obj.Results.CD0Landing      = DM.DragPolarLanding(0);
obj.Results.OswaldLanding   = DM.eLanding;

% Cruise L/D ratio
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
CruiseMass = sqrt(weightResults.HarmonicMission.MTOM*weightResults.HarmonicMission.DLM);
CLcruise = CruiseMass*ATM.Gravity / (0.5*ATM.Density*cruiseSpeed^2*obj.Aircraft.Reference.Area);
CDcruise = obj.Controller.AnalysisModules.DragModule.DragPolarClean(CLcruise);
cruiseLD = CLcruise/CDcruise;
obj.Results.CruiseLD = cruiseLD;


%% V-n diagram

MD_MC = obj.Controller.getSetting('DiveMachFactor');
nMax = obj.Controller.getSetting('MaxLoadFactor');
nMin = obj.Controller.getSetting('MinLoadFactor');


SeaAtmosphere = Atmosphere(0);

Vc = obj.Aircraft.Requirements.CruiseMach*ATM.SpeedOfSound;
Vd = obj.Aircraft.Requirements.CruiseMach*MD_MC*ATM.SpeedOfSound;

W = weightResults.HarmonicMission.MTOM * ATM.Gravity;

S = obj.Aircraft.Reference.Area;

V = linspace(0,Vd,100);

CLmaxClean = CLmaxResults.CLmax;
loading = (0.5 * SeaAtmosphere.Density * V.^2 * S * CLmaxClean)/W;
idx = find(loading < nMax,1,'last');
VmaxLoading = V(1:idx);
maxLoading = loading(1:idx);

VmaxLoading = [VmaxLoading interp1(loading,V,nMax)];
maxLoading = [maxLoading nMax];

loading = (0.5 * SeaAtmosphere.Density * V.^2 * S * CLmaxClean)/-W;
idx = find(loading > nMin,1,'last');
VminLoading = V(1:idx);
minLoading = loading(1:idx);

VminLoading = [VminLoading interp1(loading,V,nMin)];
minLoading = [minLoading nMin];

if max(VmaxLoading) <= Vc
    VmaxLoading = [VmaxLoading Vc];
    maxLoading = [maxLoading nMax];
end
if max(VmaxLoading) <= Vd
    VmaxLoading = [VmaxLoading Vd];
    maxLoading = [maxLoading nMax];
end
VmaxLoading = [VmaxLoading Vd];
maxLoading = [maxLoading 0];
if max(VminLoading) <= Vc
    VminLoading = [VminLoading Vc];
    minLoading = [minLoading nMin];
end
if max(VminLoading) <= Vd
    VminLoading = [VminLoading Vd];
    minLoading = [minLoading 0];
end

% Plot V-n diagram
h = obj.Controller.getFigure(28);
h.Name = 'V-n (Manoeuvre) diagram';
plot([Vc Vc],[nMin nMax],'g-.',[Vd Vd],[nMin nMax],'r-.',VminLoading,minLoading,'b',VmaxLoading,maxLoading,'b');
grid on
legend('V_c','V_D','location','best');
axis(axis*1.1);
xlabel('V [m/s]');
ylabel('Load factor n [-]');

PlotTool.addPlot(h,'Manoeuvre Diagram',class(obj));

%% Mission ranges

obj.Results.HarmonicRange = weightResults.HarmonicMission.Range/1000;
obj.Results.MaxPassengerRange = obj.Aircraft.Requirements.Range/1000;
if isfield(weightResults,'KinkMission')
    obj.Results.MaxFuelRange = weightResults.KinkMission.Range/1000;
end
if isfield(weightResults,'FerryMission')
    obj.Results.FerryRange = weightResults.FerryMission.Range/1000;
end


%% Calculate runway performance
% This section can be reinstate if a high-lift device sizing method exists.
HLDResults = obj.Controller.getModuleResults('HighLiftDevices');

if ~isempty(fieldnames(HLDResults))
    SeaAtmosphere = Atmosphere(0);
    if isfield(obj.Aircraft.Requirements,'MaxTakeOffLandingAltitude');
        TakeoffAtmosphere = Atmosphere(obj.Aircraft.Requirements.MaxTakeOffLandingAltitude);
    else
        TakeoffAtmosphere = SeaAtmosphere;
    end
    
    densityRatio = TakeoffAtmosphere.Density / SeaAtmosphere.Density;
    
    CLmaxClean = CLmaxResults.CLmax;
    
    CLmaxLand = CLmaxClean + HLDResults.deltaCLmax_land;
    landingDistance = ft2m( 80*(kg2lb(weightResults.Total.MLM)/m2ft(S,2))*...
        1/(densityRatio*CLmaxLand) + 1000 );
    
    CLmaxTakeoff = CLmaxClean + HLDResults.deltaCLmax_to;
    
    TOP = WS/(TW * densityRatio * CLmaxTakeoff);
    switch length(Engines)
        case 2
            takeoffDistance = TOP*0.26;
        case 3
            takeoffDistance = TOP*0.24;
        otherwise
            takeoffDistance = TOP*0.22;
    end
    
    obj.Results.TakeoffDistance = takeoffDistance;
    obj.Results.LandingDistance = landingDistance;
    
end

%% Calculate KPIs

WFB = weightResults.HarmonicMission.FFMission*weightResults.HarmonicMission.MTOM*ATM.Gravity;
WP = weightResults.HarmonicMission.PLM*ATM.Gravity;
R = (weightResults.HarmonicMission.Range/1000);
M = obj.Aircraft.Requirements.CruiseMach;
V = M * ATM.SpeedOfSound;
OEW = weightResults.OEM*ATM.Gravity;
MTOW = weightResults.HarmonicMission.MTOM*ATM.Gravity;

PRE = WP*R/WFB;
cruiseSFC = engineResults.CruiseSFC;
X = (V*cruiseLD)/cruiseSFC;

obj.Results.KPI.PRE = PRE;
obj.Results.KPI.X = X;
obj.Results.KPI.Z = R/X;

obj.Results.KPI.PayloadEfficiency = WP/WFB;

obj.Results.KPI.VEM = PRE/MTOW;
obj.Results.KPI.VEO = PRE/OEW;
obj.Results.KPI.VEMPX = (PRE/MTOW)*WP/X;
obj.Results.KPI.VEOPX = (PRE/OEW)*WP/X;

run@AnalysisModule(obj);

end

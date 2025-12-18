function toExcel(C,xlsFileName,sheetName)

if nargin < 3
    sheetName = C.Aircraft.Name;
end
if nargin < 2
    xlsFileName = 'initiatorOutput.xlsx';
end

dataTable = {};

    function addln(varargin)
        args = varargin;
        if numel(dataTable) ~= 0
            tableSize = size(dataTable);
            if nargin < tableSize(2)
                args = [varargin cell(1,tableSize(2)-nargin)];
            elseif nargin > tableSize(2)
                newTab = cell(tableSize(1),nargin);
                newTab(1:tableSize(1),1:tableSize(2)) = dataTable;
                dataTable = newTab;
            end
        end
        dataTable(size(dataTable,1)+1,:) = args;
    end

addln(C.Aircraft.Name);
addln();

missionRequirements = C.Aircraft.MissionRequirements.Mission;
hamonicRequirements = C.Aircraft.Requirements;

configParam = C.Aircraft.ConfigurationParameters;
perfParam = C.Aircraft.PerformanceParameters;

addln('Requirements & parameters');

addln('Missions');
for idx = 1:length(missionRequirements)
    mission = missionRequirements{idx};
    addln(mission.Name);
    addln('Pax',mission.Pax,'-');
    addln('PLM',mission.PayloadMass,'kg');
    addln('Range',mission.Range,'km');
    addln('Mach',mission.CruiseMach,'km');
    addln('Altitude',mission.Altitude,'m');
    if idx == 1
        addln('Take-off distance',mission.TakeOffDistance,'m');
        addln('Landing distance',mission.LandingDistance,'m');
        addln('Altitude',mission.Altitude,'m');
        addln('Time-to-climb',mission.TimeToClimb(1),'min')
        addln('Time-to-climb',mission.TimeToClimb(2),'m')
        addln('Loiter time',mission.LoiterTime,'min');
        addln('Divergence range',mission.DivRange,'km');
        addln('Classification',mission.AirportClassification,'-');
    end
    addln();
end

twws = C.SizingModules.WingThrustLoading.Results;
addln('W/S',twws.WS,'-');
addln('T/W', twws.TW,'-');
addln();

wing = C.Aircraft.findPart('MainWing');
addln('Wing');
addln('AR',configParam.WingAspectRatio,'-');
addln('Root airfoil',configParam.RootAirfoil);
addln('Tip airfoil',configParam.TipAirfoil);
addln('Apex (x)',wing.Position(1),'m');

    function writeWing(w)
        eqWing = w.equivalentWing;
        addln('Planform',eqWing.S,'m^2');
        addln('Span',eqWing.Span,'m^2');
        addln('Sweep',eqWing.SweepLE,'deg');
        addln('Taper',eqWing.Taper,'deg');
        addln('Dihedral',eqWing.Dihedral,'deg');
        addln('Root chord',eqWing.RootChord,'deg');
        addln('Tip chord',eqWing.TipChord,'deg');
        addln('MAC',eqWing.MAC,'deg');
        addln();
    end

if isa(wing,'BoxWing')
    addln('Longitudinal stagger',wing.WingDistance(1),'m');
    addln('Vertical stagger',wing.WingDistance(3),'m');
    
    addln('Planform',wing.Area,'m^2');
    
    addln('Front wing');
    writeWing(wing.FrontWing)
    
    addln('Rear wing');
    writeWing(wing.RearWing)
else
    writeWing(wing);
end
    

fuselage = C.Aircraft.findPart('Fuselage');
if ~isempty(fuselage)
    addln('Fuselage');
    addln('Diameter',fuselage.Diameter,'m');
    addln('Length',fuselage.Length,'m');
    addln();
end

ht = C.Aircraft.findPart('HorizontalTail');
if ~isempty(ht)
    addln('Horizontal tail');
    writeWing(ht);
    addln();
end

vt = C.Aircraft.findPart('VerticalTail');
if ~isempty(vt)
    addln('Vertical tail');
    if iscell(vt)
        addln('Number of tails',numel(vt))
        vt = vt{1};
    end
        writeWing(vt);
end

engine = C.Aircraft.findPart('Engine');
if ~isempty(engine)
    addln('Engines');
    if iscell(engine)
        addln('Number of engines',numel(engine))
        engine = engine{1};
    end
    addln('Type',engine.Type);
    addln('Diameter',engine.Diameter,'m');
    addln('Fan diameter',engine.FanDiameter,'m');
    addln('Length',engine.Length,'m');
    addln('Thrust',engine.Thrust,'m');
    addln('BPR',engine.BypassRatio,'-');
    addln('SFC',C.Results.EngineModel.CruiseSFC);
    addln();
end

addln('Weights');
weight = C.AnalysisModules.Class2WeightEstimation.ModuleInput.WeightResults;
addln('MTOM',weight.HarmonicMission.MTOM,'kg');
addln('OEM',weight.OEM,'kg');
addln();
addln('Harmonic mission');
addln('PLM',weight.HarmonicMission.PLM,'kg');
addln('FM',weight.HarmonicMission.FM,'kg');
addln('ZFM',weight.HarmonicMission.ZFM,'kg');
addln('PRE',weight.HarmonicMission.PLM*hamonicRequirements.Range/weight.HarmonicMission.FM,'km');
addln();

addln('Input missions');
for idx = 1:length(weight.InputMissions)
    mission = weight.InputMissions{idx};
    addln(mission.MissionName);
    addln('TOM',mission.TOM,'kg');
    addln('PLM',mission.PLM,'kg');
    addln('FM',mission.FM,'kg');
    addln('ZFM',mission.ZFM,'kg');
    addln('PRE',mission.PLM*missionRequirements{idx}.Range/mission.FM,'km');
    addln();
end

partNames = fieldnames(weight.Parts);
nParts = numel(partNames);
partMasses = zeros(1,nParts);
for idx = 1:nParts
    partResults = Class2WeightEstimation.sumStruct(weight.Parts.(partNames{idx}));
    partMasses(idx) = partResults.Mass;
end

[~,ind] = sort(partMasses,'descend');
for idx = 1:nParts
    addln(partNames{ind(idx)},partMasses(ind(idx)),'kg');
end
addln();

C.resetModule('DragModule')
C.runModule('DragModule')

addln('Aerodynamics');
avlRes = C.Results.AVLVLM.DesignCruise.Cruise;
addln('CL cruise',avlRes.CL,'-');
addln('elevator',avlRes.Trim.elevator,'deg');
addln('CDi (trimmed)',avlRes.CD*1e4,'cts');

drag = C.Results.DragModule;
parasiteDrag = C.Results.ParasiteDragEstimation;

addln('CD0',drag.CD0*1e4,'cts');

addln('Oswald',max(drag.eCruise),'-');
addln('L/Dmax',drag.LDmax,'-');

addln('CLmax clean',perfParam.CLmaxClean);
addln('CLmax landing',perfParam.CLmaxLanding);
addln('CLmax take-off',perfParam.CLmaxTakeOff);
addln();

componentNames = fieldnames(parasiteDrag.Components);
nComp = numel(componentNames);
componentDrag = zeros(1,nComp);
for idx = 1:nComp
    component = parasiteDrag.Components.(componentNames{idx});
    if isfield(component,'CDf')
        componentDrag(idx) = interp1(drag.CL,component.CDf,avlRes.CL);
    elseif isfield(component,'CDl')
        cDp = component.CD0 + component.CDb;
        cDl = interp1(drag.CL,component.CDl,avlRes.CL);
        componentDrag(idx) = cDp + cDl;
    elseif isfield(component,'CD0')
        componentDrag(idx) = component.CD0;
    else
        error('Invalid drag results');
    end
end

addln('Component parasite drag');
[~,ind] = sort(componentDrag,'descend');
for idx = 1:nComp
    addln(componentNames{ind(idx)},componentDrag(ind(idx))*1e4,'cts');
end

xlswrite(xlsFileName,dataTable,sheetName);

end

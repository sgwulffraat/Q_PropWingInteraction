%% Function to run the FEM wing weight estimation
% input is file name of converged initiator controller file e.g.
% res =run_FEM('TP_tip_med_02-converged.mat'
% This file should be present in the data directory

function self = run_FEM(name, set)

cd ..;
cd ..;
cd Data/Design/Modified;

design = sprintf('%s.mat', name);
C = load(design);
cd ..;
cd ..;
cd ..;
% cd ..;
cd Initiator;

self.Controller = C.obj;
self.Aircraft = C.obj.Aircraft;

splt = split(design, '/');
name = erase(splt(end), '.mat');
design = sprintf('%s_wingsys.mat', string(name));

if strcmp(set,'full')
    warning('off','all')
    wingsys = load(design);
    wingsys = wingsys.wingsys_;
    warning('on','all')
    avl = false;
elseif  strcmp(set,'clean') 
    splt = split(design, '_');
    jn = string(join(splt(1:6), '_'));
    clean_name = sprintf('%s_clean.mat', jn);
    warning('off','all')
    wingsys = load(clean_name);
    wingsys = wingsys.wingsys_;
    warning('on','all')
    avl = false;
    
elseif strcmp(set, 'avl')
    avl = true;
end





loadFactor = self.Controller.getSetting('MaxLoadFactor');

wingPart = self.Aircraft.findPart('MainWing');
engines = self.Aircraft.findPart('Engine');
undercarriage = self.Aircraft.findPart('LandingGear');

hasFlaps = self.Controller.getSetting('HasFlaps');
if isnan(hasFlaps)
    hasFlaps = true;
end

hasSlats = self.Controller.getSetting('HasSlats');
if isnan(hasSlats)
    hasSlats = true;
end

hasSpoilers = self.Controller.getSetting('HasSpoilers');
if isnan(hasSpoilers)
    hasSpoilers = true;
end

weightResults = self.Controller.getModuleResults('Class2WeightEstimation');

if isa(wingPart,'Wing')
    wingType = 'cantilever';
    wingParts = {wingPart};
    wingNames = {removeSpaces(wingPart.Name)};
    nBeams = 40;   
elseif isa(wingPart,'BoxWing')
    wingType = 'boxwing';
    [~,~,~,wingParts] = wingPart.getGeometry;
    % re-order
    wingParts = [wingParts(1) wingParts(3) wingParts(2)];
    
    wingNames = cellfun(@(p) removeSpaces(p.Name), wingParts, 'UniformOutput', false);
    nBeams = [30 20 30];
    if strcmpi(wingParts{2}.Shape,'StraightFillet')
        nBeams(2) = nBeams(2) + 2*ceil(wingParts{2}.vGridSize/2);
    end   
else
    error('Unkown wing part');
end

surfaces = struct;
for idx = 1:length(wingParts)
    
    wingPart = wingParts{idx};
    
    surface = struct;
    
    % data for FEM sizing
    surface.name = wingNames{idx};
    surface.nBeams = nBeams(idx);
    
    if isprop(wingPart,'FuelTank') && wingPart.FuelTank.HasTank
        surface.fuelStartEta = wingPart.FuelTank.SpanPosition(1);
        surface.fuelEndEta = wingPart.FuelTank.SpanPosition(2);
    else
        surface.fuelStartEta = nan;
        surface.fuelEndEta = nan;
    end
    
    if isprop(wingPart,'Spars')
        sparLocs = reshape([wingPart.Spars.ChordFractions],[],length(wingPart.Spars))';
    else
        sparLocs = repmat(wingPart.SparPositions',1,length(wingPart.Sections));
    end
    
    surface.section = struct;
    
    sections = wingPart.Sections;
    [x,y,z] = wingPart.outerPoints;
    
    if strcmp(wingType,'boxwing') && idx == 3 % flip rear wing
        sections = fliplr(sections);
        x = fliplr(x);
        y = fliplr(y);
        z = fliplr(z);
        sparLocs = fliplr(sparLocs);
    end
    
    for jdx = 1:length(sections)
        [upperPnts,lowerPnts] = sections(jdx).separateAirfoil;
        surface.section(jdx).upperPnts = upperPnts;
        surface.section(jdx).lowerPnts = lowerPnts;
        surface.section(jdx).leLocation = [x(1,jdx) y(1,jdx) z(1,jdx)];
        surface.section(jdx).chord = sections(jdx).Chord;
        surface.section(jdx).tc = sections(jdx).TcRatio;
        surface.section(jdx).frontSparFraction = sparLocs(1,jdx);
        rearIdx = 1;
        rearSpar = nan;
        while isnan(rearSpar)
            rearIdx = rearIdx + 1;
            rearSpar = sparLocs(rearIdx,jdx);
        end
        surface.section(jdx).rearSparFraction = rearSpar;
    end
    
    % data for mass correction
    if avl
        surface.area = wingPart.planform;
    else
        surface.area = wingsys.S;
    end
    
    surface.span = wingPart.Span;
    surface.symmetric = true;
    
    nGear = 0;
    for jdx = 1:length(undercarriage)
        if strcmp(undercarriage{jdx}.Location,wingPart.Name)
            nGear = nGear + 1;
        end
    end
    surface.nLandingGear = nGear;
    
    nEngines = 0;
    propulsionMass = 0;
    for jdx = 1:length(engines)
        if strcmp(engines{jdx}.Location,wingPart.Name)
            nEngines = nEngines + 1;
            engineData = Class2WeightEstimation.sumStruct(weightResults.Parts.(removeSpaces(engines{jdx}.Name)));
            propulsionMass = propulsionMass + engineData.Mass;
        end
    end
    
    surface.nEngines = nEngines;
    surface.engineMass = propulsionMass;
    
    surface.leadingEdgeArea = wingPart.SparPositions(1)*wingPart.planform;
    surface.trailingEdgeArea = (1-wingPart.SparPositions(2))*wingPart.planform;
    
    isMainWing = strcmp(wingPart.Type,'MainWing');
    
    if isMainWing
        surface.fuselageConnection = true;
    else
        surface.fuselageConnection = false;
    end
    
    if isMainWing && hasSlats
        surface.leDevices = 'slat';
        surface.leDevicesArea = 0.15*wingPart.planform;
    else
        surface.leDevices = 'none';
        surface.leDevicesArea = 0;
    end
    
    if isMainWing && hasFlaps
        surface.teDevices = 'singleSlotted';
        surface.teDevicesArea = (1-wingPart.SparPositions(2))*0.8*wingPart.planform; % 20% assumed to be aileron
    else
        surface.teDevices = 'none';
        surface.teDevicesArea = 0;
    end
    
    if isMainWing
        surface.aileronArea = (1-wingPart.SparPositions(2))*0.2*wingPart.planform;
    else
        surface.aileronArea = 0;
    end
    
    if isMainWing && hasSpoilers
        surface.spoilerArea = 0.06*wingPart.planform;
    else
        surface.spoilerArea = 0;
    end
    
    if idx == 1
        surfaces = surface;
    else
        surfaces(idx) = surface;
    end
    
end

if avl

    avlResults = self.Controller.getModuleResults('AVLVLM');
    pullupResults = avlResults.DesignCruise.CLPullup;
    
else
    pullupResults = wingsys;
end

atm = Atmosphere(self.Aircraft.Requirements.Altitude+ft2m(3000));
criticalSpeed = (self.Aircraft.Requirements.CruiseMach+0.04)*atm.SpeedOfSound;
dynamicPressure = 0.5*atm.Density*criticalSpeed^2;

loadNames = {'mtomPullup', 'zfmPullup'};
hasFuel = [true false];
weights = [weightResults.HarmonicMission.MTOM weightResults.HarmonicMission.ZFM];

loadCases = struct.empty;

for iLoad = 1:numel(loadNames)
    
    nAero = 0;
    nFuel = 0;
    
    clRequired = loadFactor * weights(iLoad) * 9.81 /...
        (dynamicPressure * surface.area);
    loadScalingFactor = clRequired / pullupResults.CL;
    
    
    for idx = 1:length(wingParts)
        
        if avl
            if isa(wingParts{idx},'Connector')
                continue
            end

            surfResults = pullupResults.Surfaces.(wingNames{idx});

            aeroEta = (surfResults.Y/max(y(1,:)))';
            area = surfResults.Area';
            chord = surfResults.Chord';
            cl = surfResults.Cl';
            cd_ = surfResults.Cd';
            cm = surfResults.Cm';

            if strcmp(wingType,'boxwing') && idx == 3 % flip rear wing
                aeroEta = flipud(1-aeroEta);
                chord = flipud(chord);
                cl = -1*flipud(cl);
                cd_ = flipud(cd_);
                cm = -1*flipud(cm);
            end
        else
            
            surfResults = wingsys.table;
            aeroEta = (surfResults.y/max(surfResults.y));
            n = find(aeroEta>0);
            aeroEta = aeroEta(n);
            area = surfResults.area(n);
            chord = surfResults.chord(n);
            cl = surfResults.cl(n);
            cd_ = surfResults.cd(n);
            cm = surfResults.cm(n);
    
        end
        
        lift = loadScalingFactor * dynamicPressure * cl .* area;
        drag = loadScalingFactor * dynamicPressure * cd_ .* area;
        pitchMoment = loadScalingFactor * cm * dynamicPressure .* area .* chord;
        
        nAero = nAero + 1;
        loadCases(iLoad).name = loadNames{iLoad};
        loadCases(iLoad).aero(nAero).surface = wingNames{idx};
        loadCases(iLoad).aero(nAero).eta = aeroEta;
        loadCases(iLoad).aero(nAero).lift = lift;
        loadCases(iLoad).aero(nAero).drag = drag;
        loadCases(iLoad).aero(nAero).pitchMoment = pitchMoment;
        
        if hasFuel(iLoad) && wingParts{idx}.FuelTank.HasTank
            nFuel = nFuel + 1;
            loadCases(iLoad).fuel(nFuel).surface = wingNames{idx};
            loadCases(iLoad).fuel(nFuel).mass = wingParts{idx}.FuelTank.Mass/2;
        end
        loadCases(iLoad).loadFactor = [0 0 loadFactor];
    end
    
    nDiscreteLoads = 0;
    for idx = 1:length(engines)
        if ismember(removeSpaces(engines{idx}.Location), wingNames)
            if engines{idx}.Position(2) > 0
                nDiscreteLoads = nDiscreteLoads + 1;
                engineData = Class2WeightEstimation.sumStruct(weightResults.Parts.(removeSpaces(engines{idx}.Name)));
                surfaceName = wingNames{ismember(wingNames,removeSpaces(engines{idx}.Location))};
                loadCases(iLoad).discrete(nDiscreteLoads).surface = surfaceName;
                
                engineEta = engines{idx}.LocationFracs(2);
                if strcmp(wingType,'boxwing') && find(ismember(wingNames,surfaceName)) == length(wingNames)
                    engineEta = 1-engineEta;
                end
                
                loadCases(iLoad).discrete(nDiscreteLoads).eta = engineEta;
                loadCases(iLoad).discrete(nDiscreteLoads).location = engineData.CG;
                loadCases(iLoad).discrete(nDiscreteLoads).forces = [0 0 -loadFactor*atm.Gravity*engineData.Mass];
                loadCases(iLoad).discrete(nDiscreteLoads).moments = [0 0 0];
            end
        end
    end
end
    
correctionFactor = self.Controller.getSetting('FemWingWeightCorrectionFactor');
maxIter = self.Controller.getSetting('FemWingWeightMaxIter');
maxDeviation = self.Controller.getSetting('FemWingWeightMaxDeviations');
maxChange = self.Controller.getSetting('FemWingWeightMaxDeviations');
showIter = self.Controller.getSetting('FemWingWeightShowIterations');
showPlot = self.Controller.getSetting('FemWingWeightShowPlots');
trimTreshold = self.Controller.getSetting('FemWingWeightTrimmingFactorTreshold');

results = aswe.EstimateSurfaces(surfaces,loadCases,...
    weightResults.HarmonicMission.MTOM,weightResults.HarmonicMission.MLM,...
    'WingType',wingType, 'ShowPlots',showPlot,'WingBoxCorrection',correctionFactor,...
    'MaxIter',maxIter,'MaxDeviations',maxDeviation,'MaxAbsChange',maxChange,'Verbose',showIter,...
    'TrimmingFactorTreshold',trimTreshold);


total = sum(structfun(@(w) w.mass, results));

% check for override & scale results
% if isfield(self.ModuleInput, 'totalMass') && ~isnan(self.ModuleInput.totalMass)
%     factor = self.ModuleInput.totalMass / total;
%     disp(['Using wing mass from input file: ' num2str(self.ModuleInput.totalMass) ' kg']);
% else
%     factor = 1;
% end
factor = 1;
for idx = 1:length(wingNames)
    name = wingNames{idx};
    self.Results.(name).Mass = results.(name).mass * factor;
    self.Results.(name).CG = results.(name).cg * factor;
    self.Results.(name).Inertias = results.(name).inertias * factor;
    self.Results.(name).Breakdown = results.(name).breakdown;
end

self.pullupResults = pullupResults;
fprintf('\nASWE: Total wing mass: %g\n',total * factor);
cd ..;
cd Matlab;
cd 'Wing Level';

end


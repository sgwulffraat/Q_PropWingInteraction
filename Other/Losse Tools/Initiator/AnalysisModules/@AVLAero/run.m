function run(self)

%% Create Geometry input

% Get aircraft CG
weightResults = self.Controller.getModuleResults('Class2WeightEstimation');
referencePoint = weightResults.TotalCGHarmonic;

% Create header object
header = avl.Header('Title', self.Aircraft.Name,...
    'Mach', self.Aircraft.Requirements.CruiseMach,...
    'ReferenceArea', self.Aircraft.Reference.Area,...
    'ReferenceChord', self.Aircraft.Reference.Chord,...
    'ReferenceSpan', self.Aircraft.Reference.Span,...
    'ReferencePoint', referencePoint);

% Get wings
wings = self.Aircraft.findPart('AllWings');

n = length(wings);
additionalParts = {};
mask = true(1,n);
for idx = 1:n
    if isa(wings{idx}, 'BoxWing')
        [~,~,~,bowWingParts] = wings{idx}.getGeometry;
        additionalParts = [additionalParts bowWingParts];
        mask(idx) = false;
    end
end
wings = [additionalParts wings(mask)];

% get panneling parameters
nChordwise = self.Controller.getSetting('AVLChordwisePanels');
nSpanwise = self.Controller.getSetting('AVLSpanwisePanels');

% create avl geometry
surfaces = [];
for idx = 1:length(wings)
    wing = wings{idx};
    
    hasElevator = [contains(wing.Controls, 'elevator') false] + ...
        [false contains(wing.Controls, 'elevator')];
    
    sections = [];
    for jdx = 1:length(wing.Sections)
        section = wing.Sections(jdx);
        avlSection = avl.Section('Chord', section.Chord,...
            'LeadingEdgePoint', section.Position - wing.Position,...
            'Angle', section.Twist,...
            'Airfoil', avl.AirfoilType.Data,...
            'XData', section.SourceData(:,1),...
            'ZData', section.SourceData(:,2));
        if hasElevator(jdx)
            avlSection.Controls = avl.Control('Name', 'elevator',...
                'Gain', 1.0, 'XHinge', wing.ControlHinge, ...
                'DuplicateSign', 1);
        end
        sections = [sections avlSection];
    end
    
    surface = avl.Surface('Name', wing.Name,...
        'Translate', wing.Position,...
        'Angle', wing.Orientation(2),...
        'Sections', sections,...
        'NChordwise', nChordwise,...
        'ChordSpacing', avl.Spacing.Cosine,...
        'NSpanwise', nSpanwise,...
        'SpanSpacing', avl.Spacing.Cosine);
    if wing.Symmetric
        surface.YDuplicate = 0.0;
    end
    surfaces = [surfaces surface];
end

avlGeometry = avl.Geometry('Header', header,...
    'Surfaces', surfaces);

%% Create run cases input

% TODO: Fix hardcoded ranges
alpha = linspace(0,10,3);
mach = linspace(0,self.Aircraft.Requirements.CruiseMach,2);
elevator = linspace(-10,10,3);

[machSweep, alphaSweep, elevatorSweep] = ndgrid(mach,alpha,elevator);

n = 1;
cases = avl.RunCase.empty;
for mIdx = 1:length(mach)
    for aIdx = 1:length(alpha)
        for eIdx = 1:length(elevator)
            newCase = avl.RunCase.fromGeometry(avlGeometry);
            newCase.States('X_cg') = referencePoint(1);
            newCase.States('Y_cg') = referencePoint(2);
            newCase.States('Z_cg') = referencePoint(3);
            newCase.Number = n;
            newCase.Alpha = alphaSweep(mIdx, aIdx, eIdx);
            newCase.States('Mach') = machSweep(mIdx, aIdx, eIdx);
            newCase.elevator = elevatorSweep(mIdx, aIdx, eIdx);
            cases(mIdx, aIdx, eIdx) = newCase;
            n = n + 1;
        end
    end
end

%% Run AVL
results = self.runAVL(avlGeometry, cases);

% restructure results
n = 1;
for mIdx = 1:length(mach)
    for aIdx = 1:length(alpha)
        for eIdx = 1:length(elevator)
            if n == 1
                caseResults = results(n);
            else
                caseResults(mIdx,aIdx,eIdx) = results(n);
            end
            n = n + 1;
        end
    end
end

%% Create results

self.CaseResults = caseResults;

machResult = self.getParameterInStruct(caseResults, {'Totals', 'Mach'});
alphaResult = self.getParameterInStruct(caseResults, {'Totals', 'Alpha'});
elevatorResult = self.getParameterInStruct(caseResults, {'Totals', 'elevator'});

self.CaseData.Mach = machResult;
self.CaseData.Alpha = alphaResult;
self.CaseData.Elevator = elevatorResult;

% Get totals result
allFields = fieldnames(caseResults(1).Totals);

self.Totals = struct;
for fIdx = 1:length(allFields)
    fName = allFields{fIdx};
    self.Totals.(fName) = self.getParameterInStruct(caseResults, {'Totals', fName});
end

% Get surface results
surfaceNames = fieldnames(caseResults(1).SurfaceForces);
self.SurfaceForces = struct;
for idx = 1:length(surfaceNames)
    sName = surfaceNames{idx};
    self.SurfaceForces.(sName) = struct;
    varNames = fieldnames(caseResults(1).SurfaceForces.(sName));
    for vIdx = 1:length(varNames)
        vName = varNames{vIdx};
        self.SurfaceForces.(sName).(vName) = self.getParameterInStruct(caseResults, {'SurfaceForces', sName, vName});
    end
end

% Get lifting surface strip loads (Cl, Cd, Cm)
clResult = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'cl');
cdResult = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'cd');
cmResult = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'cm_c4');

% Chords and Y are the same for every case
yResults = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'Yle');
yResults = yResults(1);
chordResult = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'Chord');
chordResult = chordResult(1);
areaResult = self.getColumnsFromDataSets(caseResults, {'StripForces'}, 'Area');
areaResult = areaResult(1);

self.StripForces.Y = yResults;
self.StripForces.Cl = clResult;
self.StripForces.Cd = cdResult;
self.StripForces.Cm = cmResult;
self.StripForces.Chord = chordResult;
self.StripForces.Area = areaResult;

% Get derivatives
allFields = fieldnames(caseResults(1).StabilityDerivatives);

self.StabilityDerivatives = struct;
for fIdx = 1:length(allFields)
    fName = allFields{fIdx};
    self.StabilityDerivatives.(fName) = self.getParameterInStruct(caseResults, {'StabilityDerivatives', fName});
end

allFields = fieldnames(caseResults(1).BodyAxisDerivatives);

self.BodyAxisDerivatives = struct;
for fIdx = 1:length(allFields)
    fName = allFields{fIdx};
    self.BodyAxisDerivatives.(fName) = self.getParameterInStruct(caseResults, {'BodyAxisDerivatives', fName});
end

% Write totals for the cruise CL
ATM = Atmosphere(self.Aircraft.Requirements.Altitude);
cruiseMach = self.Aircraft.Requirements.CruiseMach;
cruiseCL = (weightResults.HarmonicMission.MTOM * ATM.Gravity) / ...
    (0.5*ATM.Density*(cruiseMach*ATM.SpeedOfSound)^2*self.Aircraft.Reference.Area);
polar = self.getTrimmedPolar(cruiseMach, 0:12);
cruiseAlpha = interp1(polar.CL, polar.Alpha, cruiseCL);
cruiseTrim = interp1(polar.CL, polar.elevator, cruiseCL);

self.Results.MTOMCruise = self.getTotals(cruiseMach, cruiseAlpha, cruiseTrim);

run@AnalysisModule(self);

end


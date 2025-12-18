function sizingData = CreateWingSizingData(surfaces, loadCases, varargin)
%CREATEWINGSIZINGDATA Create sizingData structure
% input: structure with fields:
%  For each surface, section
%   surfaces().name
%   surfaces.boomsParam  'constant', '#point'
%   surfaces.skinsParam  'constant', '#point'
%   surfaces.sparParam   'constant', '#point'
%   surfaces().section().airfoil
%   surfaces().section().leLocation
%   surfaces().section().chord
%   surfaces().section().frontSparFraction
%   surfaces().section().rearSparFraction
%   surfaces().nBeams = [1xnSection-1]
%   surfaces().fuelStartEta
%   surfaces().fuelEndEta
%
% For each load-case, surface
%   loadCases().name
%   loadCases().aero().surface
%   loadCases().aero().eta
%   loadCases().aero().lift
%   loadCases().aero().drag
%   loadCases().aero().pitchMoment
%   loadCases().fuel().surface
%   loadCases().fuel().mass
%   loadCases().discrete().surface
%   loadCases().discrete().eta
%   loadCases().discrete().location
%   loadCases().discrete().forces
%   loadCases().discrete().moments

% Options & settings
options.WingType = 'cantilever';  % 'cantilever' or 'boxwing'

options.Material = 'al7075t6';
options.SafetyFactor = 1.5;
options.NumberOfCycles = 1;%2e5;

options.UpperBoomsCount = 2;
options.LowerBoomsCount = 2;

options.MinBoomArea = 1e-4;
options.MinSkinThickness = 2e-3;
options.MinSparThickness = 2e-3;

options = I3.ProcessArguments(options,varargin{:});

% create wing sections
nSurfaces = length(surfaces);
for iSurf = 1:nSurfaces
    thisSurface = surfaces(iSurf);
    if ~isfield(thisSurface,'section')
        error('No sections defined.');
    end
    sections = aswe.WingSection.empty;
    nSections = length(thisSurface.section);
    
    isBoxwing = strcmpi(options.WingType,'boxwing');
    if isBoxwing && iSurf > 1
        startIdx = 2;
        sections(1) = sizingData.surface(iSurf-1).sections(end);
    else
        startIdx = 1;
    end
    
    for iSection = startIdx:nSections
        thisSection = thisSurface.section(iSection);
        %         [upperCurve,lowerCurve] = thisSection.airfoil.split;
        %         upperPnts = upperCurve.sample(50,'cosine');
        %         lowerPnts = lowerCurve.sample(50,'cosine');
        upperPnts = [thisSection.upperPnts(:,1) zeros(size(thisSection.upperPnts,1),1) thisSection.upperPnts(:,2)];
        lowerPnts = [thisSection.lowerPnts(:,1) zeros(size(thisSection.lowerPnts,1),1) thisSection.lowerPnts(:,2)];
        section = aswe.WingSection('AirfoilUpper',upperPnts, ...
            'AirfoilLower',lowerPnts, ...
            'Chord',thisSection.chord,'LeLocation',thisSection.leLocation,...
            'FrontSparFraction',thisSection.frontSparFraction,...
            'RearSparFraction',thisSection.rearSparFraction);
        isFirstSection = iSurf == 1 && iSection == 1;
        isLastSection = iSurf == nSurfaces && iSection == nSections;
        if isFirstSection || (isLastSection && isBoxwing)
            section.Constraint = aswe.DisplacementRotation.encastre;
        end
        sections(iSection) = section;
    end
    
    % distribute the beam over the trunks
    leLocations = vertcat(sections.LeLocation);
    trunkSpans = sqrt(sum(diff(leLocations).^2,2));
    
    % get a first estimate by distributing them by using the spanfraction
    spanFractions = trunkSpans/sum(trunkSpans);
    nBeams = round(thisSurface.nBeams * spanFractions);
    
    % set possible 0 values to 1
    nBeams(nBeams == 0) = 1;
    
    % make sure the total number of beams is the actual setting
    while sum(nBeams) ~= thisSurface.nBeams
        % if there are too many beams, remove one from the trunk with the
        % highest beam count.
        if sum(nBeams) > thisSurface.nBeams
            [maxVal, maxIdx] = max(nBeams);
            if maxVal > 1
                nBeams(maxIdx) = maxVal - 1;
            else
                % cannot remove any beams, therefore break the while loop
                disp('Number of beams cannot be smaller than the number of trunks.');
                nBeams = ones(thisSurface.nBeams,1);
                break
            end
        else
            % if there are too little beams, add one to the trunk with the least
            % amount of beams.
            [minVal, minIdx] = min(nBeams);
            nBeams(minIdx) = minVal + 1;
        end
    end
    
    sizingData.surface(iSurf).name = thisSurface.name;
    sizingData.surface(iSurf).sections = sections;
    sizingData.surface(iSurf).nBeams = nBeams;
    sizingData.surface(iSurf).fuelStartEta = thisSurface.fuelStartEta;
    sizingData.surface(iSurf).fuelEndEta = thisSurface.fuelEndEta;
end

% add load cases to struct
sizingData.loadCases = loadCases;

% material data
material = Material(options.Material);
sizingData.material.density = material.Density;
sizingData.material.elasticModulus = material.YoungModulus;
sizingData.material.shearModulus = material.ShearModulus;
if isfield(options,'NumberOfCycles')
    factor = material.getStrength(options.NumberOfCycles)/material.TensileYieldStrength;
else
    factor = 1;
end
sizingData.material.tensileYieldStrength = factor*material.TensileYieldStrength;
sizingData.material.compressiveYieldStrength = factor*material.CompressiveYieldStrength;
sizingData.safetyFactor = options.SafetyFactor;

sizingData.nBeams = [surfaces.nBeams];
sizingData.upperBoomsCount = options.UpperBoomsCount;
sizingData.lowerBoomsCount = options.LowerBoomsCount;
sizingData.allOptions = options;

% create parameter structure
elements = {'upperBooms','lowerBooms','upperSkins',...
    'lowerSkins','frontSpar','rearSpar'};
nElements = [sizingData.upperBoomsCount sizingData.lowerBoomsCount ...
    sizingData.upperBoomsCount-1 sizingData.lowerBoomsCount-1 1 1];
values = [options.MinBoomArea options.MinBoomArea...
    options.MinSkinThickness options.MinSkinThickness...
    options.MinSparThickness options.MinSparThickness];
nBeams = sizingData.nBeams;

params = struct;
for iSurf = 1:length(nBeams)
    for iElem = 1:length(elements)
        val = ones(nBeams(iSurf), nElements(iElem)) * values(iElem);
        params(iSurf).(elements{iElem}) = val;
    end
end

sizingData.InitialParams = params;

end

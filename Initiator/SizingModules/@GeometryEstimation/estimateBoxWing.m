function estimateBoxWing(obj)
%ESTIMATEBOXWING Estimates the boxwing parameters

% TC ratio scaling: scales [0.16 0.12 0.10] (Code added for optimiser)
if isfield(obj.Aircraft.ConfigurationParameters,'TcScalingFactor')
    obj.ModuleInput.WingTcRatios = [0.16 0.12 0.10] * ...
        obj.Aircraft.ConfigurationParameters.TcScalingFactor;
end

MainWings = obj.Aircraft.findPart('MainWing',true);

%% Set main wing parameters
aspectRatio = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
referenceArea = obj.ReferenceArea;

if isfield(obj.Aircraft.ConfigurationParameters,'WingAreaRatio')
    wingAreaRatio = obj.Aircraft.ConfigurationParameters.WingAreaRatio;
else
    wingAreaRatio = 1;
end

if isfield(obj.Aircraft.ConfigurationParameters,'WingSpanRatio')
    wingSpanRatio = obj.Aircraft.ConfigurationParameters.WingSpanRatio;
else
    wingSpanRatio = 1;
end

areaFront = wingAreaRatio * (referenceArea / ( 1 + wingAreaRatio) );
areaRear = (referenceArea / ( 1 + wingAreaRatio) );

maxSpan = sqrt(aspectRatio * obj.Aircraft.Reference.Area);

if wingSpanRatio < 1
    spanFront = maxSpan;
    spanRear = spanFront/wingSpanRatio;
else
    spanRear = maxSpan;
    spanFront = spanRear*wingSpanRatio;
end

%% Sections

sectionsFront = obj.getSections(false);
sectionsAft = obj.getSections(false);

if isfield(obj.ModuleInput,'WingTcRatios')
    tcRatios = obj.ModuleInput.WingTcRatios;
    if length(tcRatios)~=length(sectionsFront)
        error('ModuleInput WingTcRatios not equal to number of airfoil sections!')
    end
    for i = 1:length(sectionsFront)
        sectionsFront(i).TcRatio = tcRatios(i);
        sectionsAft(i).TcRatio = tcRatios(i);
    end
else
    tcRatios = arrayfun(@(profile) profile.TcRatio,sectionsFront);
end

%% Sweep & Taper

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
cruiseMach = obj.Aircraft.Requirements.CruiseMach;
cLcruise = (obj.WeightResults.HarmonicMission.MTOM*ATM.Gravity)/...
        (0.5 * ATM.Density * (cruiseMach*ATM.SpeedOfSound)^2 * referenceArea);

sectionPositions = [0 1];
avgTC = sum( (tcRatios(1:end-1) + diff(tcRatios)./2) .* diff(sectionPositions)) ...
    / sum(diff(sectionPositions));

if isfield(obj.ModuleInput,'FrontWingSweep')
    frontWingSweepQc = obj.ModuleInput.FrontWingSweep;
elseif isfield(obj.Aircraft.ConfigurationParameters,'FrontWingSweep')
    frontWingSweepQc = obj.Aircraft.ConfigurationParameters.FrontWingSweep;
else
    frontWingSweepQc = obj.getSweep(cruiseMach,cLcruise,avgTC,spanFront/2,areaFront);
end

if isfield(obj.ModuleInput,'RearWingSweep')
    rearWingSweepQc = obj.ModuleInput.FrontWingSweep;
elseif isfield(obj.Aircraft.ConfigurationParameters,'RearWingSweep')
    rearWingSweepQc = obj.Aircraft.ConfigurationParameters.RearWingSweep;
else
    rearWingSweepQc = -obj.getSweep(cruiseMach,cLcruise,avgTC,spanRear/2,areaRear);
end

if isfield(obj.ModuleInput,'FrontWingTaper')
    frontWingTaper = obj.ModuleInput.FrontWingTaper;
else
    frontWingTaper = getTaper(obj,frontWingSweepQc);
end

if isfield(obj.ModuleInput,'RearWingTaper')
    rearWingTaper = obj.ModuleInput.RearWingTaper;
else
    rearWingTaper = getTaper(obj,rearWingSweepQc);
end

rootChordFront = 2 * areaFront / (spanFront * (1 + frontWingTaper));
rootChordRear = 2 * areaRear / (spanRear*(1 + rearWingTaper));

frontWingSweepLE = atand(tand(frontWingSweepQc) + 0.25 * rootChordFront/spanFront * (1-frontWingTaper));
rearWingSweepLE = atand(tand(rearWingSweepQc) + 0.25 * rootChordRear/spanRear * (1-rearWingTaper));

% get wing twist
if isfield(obj.Aircraft.ConfigurationParameters,'RootTwistFront')
    rootTwistFront = obj.Aircraft.ConfigurationParameters.RootTwistFront;
elseif isfield(obj.Aircraft.ConfigurationParameters,'RootTwist')
    rootTwistFront = obj.Aircraft.ConfigurationParameters.RootTwist;
else
    rootTwistFront = 0;
end

if isfield(obj.Aircraft.ConfigurationParameters,'TipTwistFront')
    tipTwistFront = obj.Aircraft.ConfigurationParameters.TipTwistFront;
elseif isfield(obj.Aircraft.ConfigurationParameters,'TipTwist')
    tipTwistFront = obj.Aircraft.ConfigurationParameters.TipTwist;
else
    tipTwistFront = 0;
end

if isfield(obj.Aircraft.ConfigurationParameters,'RootTwistRear')
    rootTwistRear = obj.Aircraft.ConfigurationParameters.RootTwistRear;
elseif isfield(obj.Aircraft.ConfigurationParameters,'RootTwist')
    rootTwistRear = obj.Aircraft.ConfigurationParameters.RootTwist;
else
    rootTwistRear = 0;
end

if isfield(obj.Aircraft.ConfigurationParameters,'TipTwistRear')
    tipTwistRear = obj.Aircraft.ConfigurationParameters.TipTwistRear;
elseif isfield(obj.Aircraft.ConfigurationParameters,'TipTwist')
    tipTwistRear = obj.Aircraft.ConfigurationParameters.TipTwist;
else
    tipTwistRear = 0;
end

twistsFront = [rootTwistFront tipTwistFront];
twistsRear = [rootTwistRear tipTwistRear];

%% Set  main wing parameters
if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput,'WingDihedral')
    wingDihedral = obj.ModuleInput.WingDihedral;
elseif isfield(obj.Aircraft.ConfigurationParameters,'WingDihedral')
    wingDihedral = obj.Aircraft.ConfigurationParameters.WingDihedral;
else
    wingDihedral = [4 -(5/3)];
end



% Added if for definition for spar positions from input
% file if applicable CNZ 16-7
if isfield(obj.Aircraft.ConfigurationParameters,'SparPositions')
    SparPositions = obj.Aircraft.ConfigurationParameters.SparPositions;
else
    SparPositions = obj.Controller.getSetting('SparPositions');
end

% Added if loop for defined/undefined connectorshape, 29-6 CNZ
if isfield(obj.Aircraft.ConfigurationParameters,'ConnectorShape')
    connectorShape = obj.Aircraft.ConfigurationParameters.ConnectorShape; % Either Straight or Bezier
else
    connectorShape = 'Straight';        % If not defined in input file, connector shape is strainght
end

MainWings{1}.ConnectorShape = connectorShape;
MainWings{1}.Span = maxSpan;
MainWings{1}.SpanRatio = wingSpanRatio;

% Sectional properties
MainWings{1}.FrontWing.Sections = sectionsFront;
MainWings{1}.FrontWing.Span = spanFront;
MainWings{1}.FrontWing.Area = areaFront;
MainWings{1}.FrontWing.RootChord = rootChordFront;
MainWings{1}.FrontWing.SweepsLE = frontWingSweepLE;
MainWings{1}.FrontWing.Tapers = frontWingTaper;
MainWings{1}.FrontWing.Dihedrals = ones(1,(length(sectionsFront)-1)) * wingDihedral(1);
MainWings{1}.FrontWing.SectionPositions = sectionPositions;
MainWings{1}.FrontWing.TcRatios = tcRatios;
MainWings{1}.FrontWing.SparPositions = SparPositions;
MainWings{1}.FrontWing.FuelTank.HasTank = true;
MainWings{1}.FrontWing.FuelTank.SpanPosition = obj.Controller.getSetting('WingFuelTankSpanPosition');
% Added 24-6 CNZ
MainWings{1}.FrontWing.Twists = twistsFront;

MainWings{1}.RearWing.Sections = sectionsAft;
MainWings{1}.RearWing.Span = spanRear;
MainWings{1}.RearWing.Area = areaRear;
MainWings{1}.RearWing.RootChord = rootChordRear;
MainWings{1}.RearWing.SweepsLE = rearWingSweepLE;
MainWings{1}.RearWing.Tapers = rearWingTaper;
MainWings{1}.RearWing.Dihedrals = ones(1,(length(sectionsAft)-1)) * wingDihedral(2);
MainWings{1}.RearWing.SectionPositions = sectionPositions;
MainWings{1}.RearWing.TcRatios = tcRatios;
MainWings{1}.RearWing.SparPositions = SparPositions;
MainWings{1}.RearWing.FuelTank.HasTank = true;
MainWings{1}.RearWing.FuelTank.SpanPosition = obj.Controller.getSetting('WingFuelTankSpanPosition');
% Added 24-6 CNZ
MainWings{1}.RearWing.Twists = twistsRear;

if isfield(obj.Aircraft.ConfigurationParameters,'Winglets')
    if strcmpi(obj.Aircraft.ConfigurationParameters.Winglets,'yes')
        if strcmp(obj.Aircraft.Type,'Prandtl')
            obj.showMessage('Prandtl plane with winglets is not possible!');
        end
    end
end

end



function estimateWing(obj)
%ESTIMATEWING Estimates the wing parameters.

% The wing is build with the following definition in mind:
% - The planform is defined by the top view of the fuselage reference
%   frame. It is not defined as the cruise-planform (perpendicular to
%   the freestream) as this would make the planform angle-of-attack
%   dependent. Also, the empirical methods used within the Initiator
%   are defined to the fuselage-frame planform.
% - Dihedral and sweep are achieved by shearing the airfoils to the
%   correct position using the spanwise location. No rotations are performed.
% - Twist is applied at the quarter chord point and rotates the chord
%   line along the Y-axis of the wing reference frame. It is not rotated
%   along the quarter chord line.
% - The object-oriented programming of the Initiator is used to link
%   wing planform properties to the airfoil (section) properties. At
%   this time, these properties are the RootChord, Tapers, Twists and
%   TcRatios. The sections ALWAYS have to be the first property to be
%   defined in the wing object, or the dependency connection will fail.
% - The dependent properties described above can still be set or queried
%   from both the wing and airfoil objects. The class definitions will
%   ensure both objects are consistent.
%
%   J.Y. Boersma

% Go into Prandtl plane exception
if strcmp(obj.Aircraft.Type,'Prandtl')
    obj.estimateBoxWing;
    return
end

%% Set main wing parameters which are valid for all configurations

aspectRatio = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
referenceArea = obj.Aircraft.Reference.Area;
referenceSpan = sqrt(aspectRatio * referenceArea);
obj.Aircraft.Reference.Span = referenceSpan;
MainWing = obj.Aircraft.findPart('MainWing');

% define wing area and span
if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    % for a BWB the span is of one singular outer wing, area does not include
    %  the fuselage planform area, this makes it non-symmetrical and mirrored.
    Fuselage = obj.Aircraft.findPart('Fuselage');
    wingArea = (referenceArea - 1.0*Fuselage.PlanformArea)/2;
    wingYloc = obj.Controller.getSetting('MainWingYPosition');
    wingSpan = (referenceSpan - Fuselage.Diameter*wingYloc)/2;
    MainWing.Symmetric = false;
    MainWing.Mirror = true;
    
else
    % for all other aircraft (except box wings) span is the full tip to tip and trapezoidal reference area
    wingArea = referenceArea;
    wingSpan = referenceSpan;
end

%% Get settings and input values

% Check for kink
if isfield(obj.Aircraft.ConfigurationParameters,'HasKink')
    Kink = obj.Aircraft.ConfigurationParameters.HasKink;
    
    if Kink % Set location of kink
        if isfield(obj.Aircraft.ConfigurationParameters,'KinkSpanLocation')
            Kink = obj.Aircraft.ConfigurationParameters.KinkSpanLocation;
        else
            Kink = obj.ModuleInput.MainWingKinkLocation;
        end
    end
else
    Kink = false;
end

% Read configuration and settings for sectional properties
[sections,sectionPositions,twists,TcRatios] = obj.getSections(Kink);

% Weighted average of tcRatios
avgTC = sum( (TcRatios(1:end-1) + diff(TcRatios)./2) .* diff(sectionPositions)) ...
    / sum(diff(sectionPositions));

%% Calculate wing parameters
% cruiseMach,CLcruise,avgTC,halfArea,halfSpan,rootChord)
% Sweep
missions = obj.Aircraft.MissionRequirements.Mission;

cruiseMach = 0;
for idx = 1:length(missions)
    if missions{idx}.CruiseMach > cruiseMach
        cruiseMach = missions{idx}.CruiseMach;
    end
end

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);

if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    % for a BWB the CL of the outer wing needs to be determined from the lift distributoin over the fuselage and wing
    [CLcOuterRatio] = obj.getLiftDistribution(obj.WeightResults.HarmonicMission.MTOM); % ratio of lift created by outer wing to total lift (MTOM)
    CLcruise = (obj.WeightResults.HarmonicMission.MTOM*CLcOuterRatio*ATM.Gravity)/...
        (0.5 * ATM.Density * (cruiseMach*ATM.SpeedOfSound)^2 * 2*wingArea);
else
    CLcruise = (obj.WeightResults.HarmonicMission.MTOM*ATM.Gravity)/...
        (0.5 * ATM.Density * (cruiseMach*ATM.SpeedOfSound)^2 * wingArea);  % Could possibly use the TOM of each mission as faster missions might have lighter mass meading to lower CL and sweep M. Brown 11-2016
end

[wingSweepLE,wingSweepQC] = obj.getSweep(cruiseMach,CLcruise,avgTC,wingSpan/2,wingArea);

% Taper
wingTaper = obj.getTaper(wingSweepQC);

% Dihedral
wingDihedral = obj.getDihedral;

% Sectional properties
[tapers,sweepsLE,dihedrals,rootChord] = obj.makeSectional(wingTaper,wingSweepLE,wingDihedral,wingSpan,wingArea,Kink);

%% Fix planform of main wing

MainWing.Sections = sections; % Has to be defined first!
MainWing.Area = wingArea;
MainWing.Span = wingSpan;
MainWing.RootChord = rootChord;
MainWing.SweepsLE = sweepsLE;
MainWing.Tapers = tapers;
MainWing.Dihedrals = dihedrals;
MainWing.SectionPositions = sectionPositions;
MainWing.SparPositions = obj.ModuleInput.SparPositions;
MainWing.FuelTank.HasTank = true;
MainWing.FuelTank.SpanPosition = obj.ModuleInput.WingFuelTankSpanPosition;
MainWing.Twists = twists;
MainWing.TcRatios = TcRatios;
MainWing.Kink = Kink;


if isfield(obj.Aircraft.ConfigurationParameters,'ForwardSweep')
    if obj.Aircraft.ConfigurationParameters.ForwardSweep
        MainWing.SweepsLE = MainWing.SweepsLE * -1;
    end
end

if isfield(obj.Aircraft.ConfigurationParameters,'Winglets') && obj.Aircraft.ConfigurationParameters.Winglets
    MainWing.Winglets = true;
end

end


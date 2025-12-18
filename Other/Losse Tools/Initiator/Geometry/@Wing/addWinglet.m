function WingletObject = addWinglet(obj)
% Adds a winglet to the wingtip of the wing.

MainWing = obj.Controller.Aircraft.findPart('MainWing');

%% Get planform of winglet
AspectRatio = obj.Controller.getSetting('WingletAspectRatio');
Taper = obj.Controller.getSetting('WingletTaper');
ToeInAngle = obj.Controller.getSetting('WingletToeInAngle');
TipTwist = obj.Controller.getSetting('WingletTwist');
Dihedral = obj.Controller.getSetting('WingletAngle');
Stagger = 0;
RootChord = MainWing.RootChord*prod(MainWing.Tapers);
Span = 0.5*AspectRatio*RootChord*(1+Taper);

% Create winglet object and define general properties
WingletObject = Wing([MainWing.Name ' Winglet'],obj.Controller);
WingletObject.Symmetric = false;
WingletObject.Mirror = true;
WingletObject.Location = MainWing.Name;
WingletObject.FuelTank.HasTank = false;
WingletObject.SectionPositions = [0 1];

%% Make airfoil sections
% Sections have to be defined before planform is written.

sections = Airfoil.empty;

% Profile names
if isfield(obj.Controller.Aircraft.ConfigurationParameters,'WingletAirfoil')
    wingletFoil = obj.Controller.Aircraft.ConfigurationParameters.WingletAirfoil;
else
    wingletFoil = obj.Controller.getSetting('DefaultAirfoil');
    if isnan(wingletFoil)
        error('DefaultFoil not set in settings.xml!');
    end
end
sectionNames = {wingletFoil, wingletFoil};

% Add properties
Twists = [ToeInAngle ToeInAngle+TipTwist];
Spans = WingletObject.SectionPositions.*Span;
for i = 1:length(sectionNames)
    sections(i) = Airfoil(obj.Controller,sectionNames{i});
    sections(i).Position = MainWing.Sections(end).Position + [0 Spans(i) 0];
end

WingletObject.Sections = sections;
WingletObject.Twists = Twists;

%% Write planform into wing object

WingletObject.Type = 'Winglet';
WingletObject.Span = Span;
WingletObject.Area = Span^2/AspectRatio;
WingletObject.RootChord = RootChord;
WingletObject.Tapers = Taper;
WingletObject.SweepsLE = 1.5*MainWing.SweepsLE(end);
WingletObject.Dihedrals = 0;


%% Winglet positioning
% Only calculate local components of position and orientation,
% as if the main wing has position/orientation equal to [0 0 0].

WingletObject.Position = [Stagger 0 0];
WingletObject.Orientation = [Dihedral 0 ToeInAngle];

end
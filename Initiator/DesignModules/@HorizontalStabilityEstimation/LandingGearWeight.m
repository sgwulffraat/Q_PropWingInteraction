function results = LandingGearWeight(obj)
%GETLANDINGGEARWEIGHT
% The landing gear position and layout is determined using similar methods
% as in the PositionLandingGear module, but using more assumptions. This
% method only supports the tricycle layout with 2 or 4 main struts. The
% aircraft can be conventional or unconventional.
% The aircraft is assumed to be composed of a single aircraft fuselage and
% one or two wing parts.

fuselagePart = obj.Aircraft.findPart('Fuselage');
wingPart = obj.Aircraft.findPart('MainWing',true);
HighWing = false;
if isa(wingPart{1},'BoxWing')
  wingPart = {wingPart{1}.FrontWing};
  HighWing = true;
end
enginePart = obj.Aircraft.findPart('Engine');

Class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');

MTOM = Class2Results.HarmonicMission.MTOM;

MinNoseGearLoad = obj.Controller.getSetting('MinNoseGearLoad');
NoseGearStowage = obj.Controller.getSetting('NoseGearStowage');

refPart = obj.Aircraft.findPart('MainPart');

fuselageLength = fuselagePart.Length;
fuselageWidth = fuselagePart.Width;

wingTotalSpan = 0;
wingTotalArea = 0;
for i = 1:size(wingPart,2)
  wingPartSpan = (wingPart{i}.Position(2) + wingPart{i}.Span);
  if wingPartSpan > wingTotalSpan
    wingTotalSpan = wingPartSpan * 2;
    wingPosition = wingPart{i}.Position;
    wingRootTE = wingPart{i}.getPosOnTrailingEdge(0);
    wingTipTE = wingPart{i}.getPosOnTrailingEdge(1);
    [MAC,xMAC,~,~] = wingPart{i}.meanAeroChord;
    ithWing = i;
  end
  wingTotalArea = wingTotalArea + wingPart{i}.planform;
end

DesignLandingMass = Class2Results.HarmonicMission.DLM;
MainGear.KneelingGear = 0; % kneeling gears are not being considered
NoseGear.KneelingGear = 0;

MainGear.Position = zeros(1,3);
NoseGear.Position = zeros(1,3);
% fixed estimate of nose gear x position
NoseGear.Position(1) = mean(NoseGearStowage)/2 * fuselageLength;


% determine lift coefficient at landing
%M = obj.Aircraft.Requirements.CruiseMach;
if ~isfield(obj.Aircraft.PerformanceParameters,'CLmaxLanding')
  %sweep = raymerFigure419(M);
  sweepsQC = obj.Aircraft.Parts.MainWing.Sweeps(0.25);
  obj.Aircraft.PerformanceParameters.CLmaxLanding = raymerFigure53(sweepsQC,7);
end
C_L_max_l = obj.Aircraft.PerformanceParameters.CLmaxLanding;

ATM = Atmosphere(0);
StallSpeedLanding = sqrt(DesignLandingMass * ATM.Gravity * 2 / ...
  (wingTotalArea * 1.225 * C_L_max_l)); % [m/s]

% determine number of main gear wheels from statistics
DatabaseHandle = obj.Controller.getModuleHandle('Database');
dbMTOM = DatabaseHandle.getReferenceAircraft('MTOM');
dbNwheels = DatabaseHandle.getReferenceAircraft('Nwheels');
C = polyfit(dbMTOM,dbNwheels,1);
a = C(1);
b = C(2);
Nwheels = MTOM * a + b;

if Nwheels > 12
  NshockStruts = 4;
else
  NshockStruts = 2;
end

% a row of wheels are at the same x position (a spanwise row)
MainGear.NWheelsPerRow = 2;
MainGear.NRows = ceil(Nwheels / MainGear.NWheelsPerRow / NshockStruts);
% only even number of wheels per bogie
MainGear.Nwheels = MainGear.NWheelsPerRow *  MainGear.NRows * NshockStruts;
MainGear.NshockStruts = NshockStruts;


% tyre statistical sizing for transport [m], Raymer p. 233
MainGear.TyreDiameter = 2.54e-2 * 1.63 * (kg2lb(MTOM) * 0.9 / MainGear.Nwheels) ^ 0.315;
MainGear.TyreThickness = 2.54e-2 * 0.1043 * (kg2lb(MTOM) * 0.9 / MainGear.Nwheels) ^ 0.480;

BogieTrack = (MainGear.NWheelsPerRow * MainGear.TyreThickness * 2.5);

% determine landing gear height from the take-off scrape angle, theta
% main gear fixed at 0.55 MAC
theta = obj.Controller.getSetting('ScrapeAngleLOF');

% use the current aircraft avg cg position for high or forward wing
CG_AC_aft = Class2Results.MTOMMission.CG + 0.1 * MAC;

if fuselageWidth/wingTotalSpan > 0.25
  % very wide fuselage: fuselage mounted gears
  MainGear.Position(1) = CG_AC_aft(1) + 0.04 * refPart.Length;
elseif wingPosition(3) > refPart.Position(3)
  % high wing
  MainGear.Position(1) = CG_AC_aft(1) + 0.04 * refPart.Length;
  HighWing = true;
elseif wingPosition(1) < 0.3 * refPart.Length && ...
    ~ismember(obj.Aircraft.Type,{'Conventional'})
  % main wing far forward
  MainGear.Position(1) = CG_AC_aft(1) + 0.04 * refPart.Length;
elseif wingPosition(1) > 0.6 * refPart.Length && ...
    ~ismember(obj.Aircraft.Type,{'Conventional'})
  % main wing far aft
  if SweepsQC > 0  % aft swept
    MainGear.Position(1) = xMAC(1) + 0 * MAC;
  else  % fwd swept
    MainGear.Position(1) = xMAC(1) + 0.4 * MAC;
  end
else
  % wing mounted main gears
  % forward or aft sweep
  if SweepsQC >= 0
    MainGear.Position(1) = xMAC(1) + 0.55 * MAC;
  else
    MainGear.Position(1) = xMAC(1) + 0.85 * MAC;
  end
end

if NshockStruts == 4
  MainGear.FuseGearLocation = fuselagePart.Name;
  MainGear.FuseGearPosition(1) = (NoseGear.Position(1) * MinNoseGearLoad ...
    - CG_AC_aft(1)) / (MinNoseGearLoad - 1);
  MainGear.xPosition = MainGear.FuseGearPosition(1);
else
  MainGear.xPosition = MainGear.Position(1);
end


% determine the position of the tailbumper on the fuselage
xfuseBottomCurve = fuselagePart.Surface.OML.X(end,:);
zfuseBottomCurve = fuselagePart.Surface.OML.Z(end,:);

% xRef = 0; % main part nose [m]
zRef = min(zfuseBottomCurve); % main part belly [m]

fuseAftFinenessRatio = fuselagePart.AftFinenessRatio;
fuseAft = fuselageLength - fuseAftFinenessRatio * fuselageLength;
fuseAftIndex = find( xfuseBottomCurve > fuseAft, 1, 'first' );

p = polyfit(xfuseBottomCurve(fuseAftIndex:end), ...
  zfuseBottomCurve(fuseAftIndex:end),3);
pp = polyder(p);

if polyval(pp,fuselageLength) < tand(theta)
  % the scrape angle of the aft fuselage does not reach theta
  xTailbumper = fuselageLength;
  zTailbumper = zfuseBottomCurve(end);
else
  pp(3) = pp(3) - tand(theta);

  r = roots(pp);
  xTailbumper = r(r > fuseAft);
  zTailbumper = polyval(p,xTailbumper);
end

if xTailbumper < wingRootTE(1) && zTailbumper > wingRootTE(3)
  xTailbumper = wingRootTE(1);
  zTailbumper = wingRootTE(3);
end

MainGear.Height = (xTailbumper - MainGear.xPosition) * tand(theta)  - ...
  (zTailbumper - zRef);

% min 6 inch clearance between tyre and fuselage
fuseMinBellyClearance = MainGear.TyreDiameter + 0.15;
if MainGear.Height < fuseMinBellyClearance
  MainGear.Height = fuseMinBellyClearance;
end


% assuming gear lateral position is determined from engine/wing clearance
InboardEngineIndex = 1;
for i = 1:size(enginePart,2)
  yEngine = enginePart{i}.Position(2);
  if yEngine > 0 && yEngine <= abs(enginePart{InboardEngineIndex}.Position(2))
    InboardEngineIndex = i;
  end
end

InboardEnginePosition = enginePart{InboardEngineIndex}.Position;

if enginePart{InboardEngineIndex}.Position(3) < wingPosition(3)
  % engine clearance
  hNacelle = MainGear.Height - zRef + InboardEnginePosition(3) ...
    - enginePart{InboardEngineIndex}.Diameter / 2;

  if hNacelle < 0
    NacelleClearance = abs(hNacelle) + enginePart{InboardEngineIndex}.Diameter / 4;
    MainGear.Height = MainGear.Height + NacelleClearance;
    hNacelle = hNacelle + NacelleClearance;
  elseif hNacelle < 0.2
    NacelleClearance = enginePart{InboardEngineIndex}.Diameter / 4;
    MainGear.Height = MainGear.Height + NacelleClearance;
    hNacelle = hNacelle + NacelleClearance;
  end

  yMainGearMin(1) = InboardEnginePosition(2) - (hNacelle - 0.15) / tand(5);
end

MainGear.Position(3) = zRef - MainGear.Height;

% wing tip clearance
hWingTip = MainGear.Height - zRef + wingTipTE(3);

yMainGearMin(2) = wingTotalSpan / 2 - (hWingTip - 0.15) / tand(5);

% sideways turnover limit
hCG = -(MainGear.Position(3) - CG_AC_aft(3));
xNoseGear = MainGear.Height * 1.5;
l_n = CG_AC_aft(1) - xNoseGear;
yMainGearMin(3) = tand(asind( hCG / (l_n * tand(63)) )) * (MainGear.Position(1) - xNoseGear);

MainGear.Position(2) = max(yMainGearMin);

if MainGear.Position(2) < fuselagePart.Width / 2
  TopLength = abs(zRef - fuselagePart.FloorZPosition);
elseif HighWing
  % main gear in centre pod
  TopLength = 0;
else
  % attached to the wing
  PctSpan = (MainGear.Position(2) - wingRootTE(2)) / (wingTipTE(2) - wingRootTE(2));
  PosOnWing = wingPart{ithWing}.getPosOnTrailingEdge(PctSpan);
  TopLength = abs(zRef - PosOnWing(3));
end

% prevent colliding gears when retracted
if MainGear.Position(2) < MainGear.Height + TopLength
  MainGear.Position(2) = MainGear.Height + TopLength + 0.15;
end

if MainGear.Position(2) < fuselagePart.Width / 2  || HighWing
  MainGear.Location = fuselagePart.Name;
else
  PctSpan = (MainGear.Position(2) - wingRootTE(2)) / (wingTipTE(2) - wingRootTE(2));
  PosOnWing = wingPart{ithWing}.getPosOnTrailingEdge(PctSpan);
  TopLength = abs(zRef - PosOnWing(3));
  for i = 1:size(wingPart,2)
    wingRootTE = wingPart{i}.getPosOnTrailingEdge(0);
    wingTipTE = wingPart{i}.getPosOnTrailingEdge(1);
    if MainGear.Position(2) > wingRootTE(2) && MainGear.Position(2) < wingTipTE(2)
      MainGear.Location = wingPart{i}.Name;
    elseif -MainGear.Position(2) < wingRootTE(2) && -MainGear.Position(2) > wingTipTE(2)
      MainGear.SecondLocation = wingPart{i}.Name;
    end
  end
end

MainGear.TopLength = wingPosition(3) - zRef + ...
  tand(wingPart{1}.Dihedrals(1)) * MainGear.Position(2);

MainGear.Length = MainGear.Height + TopLength;

if NshockStruts == 4
  if strcmp(MainGear.Location,fuselagePart.Name)
    OutboardLocation = MainGear.Position(2) - BogieTrack / 2;
  else
    OutboardLocation = fuselagePart.Width / 2;
  end
  MainGear.FuseGearPosition(2) = OutboardLocation - BogieTrack / 2;
  MainGear.FuseGearPosition(3) = MainGear.Position(3);
  MainGear.FuseGearLength = fuselagePart.FloorZPosition - MainGear.Position(3);% MainGear.Height;
end


NoseGear.Length = MainGear.Height;
NoseGear.Nwheels = 2;
NoseGear.Position(3) = zRef - NoseGear.Length;
NoseGear.Location = refPart.Name;

if MainGear.KneelingGear
  Kmp = 1.126;
else
  Kmp = 1;
end
if NoseGear.KneelingGear
  Knp = 1.15;
else
  Knp = 1;
end

Wl = kg2lb(DesignLandingMass);
Nl = 1.2 + 1; % landing load factor at cg
Lm = m2in(MainGear.Length);
if NshockStruts == 4
  Lm = m2in(mean([MainGear.Length MainGear.FuseGearLength]));
end
Ln = m2in(NoseGear.Length);
Nmw = MainGear.Nwheels;
Nnw = NoseGear.Nwheels;
Nmss = NshockStruts;
Vstall = ms2kts(StallSpeedLanding);

CreateLandingGear(obj,MainGear,NoseGear,true);

mainGearMass = lb2kg(0.0106 * Kmp * Wl^0.888 * Nl^0.25 * Lm^0.4 * ...
  Nmw^0.321 * Nmss^-0.5 * Vstall^0.1);
noseGearMass = lb2kg(0.032*Knp*Wl^0.646 * Nl^0.2 * Ln^0.5 * Nnw^0.45);

AllGearParts = obj.Aircraft.findPart('LandingGear');
nMainGear = sum(cellfun(@(P) strcmp(P.Type,'MainGear'), AllGearParts));
nNoseGear = sum(cellfun(@(P) strcmp(P.Type,'NoseGear'), AllGearParts));

for i = 1:length(AllGearParts)
    name = removeSpaces(AllGearParts{i}.Name);
    switch AllGearParts{i}.Type
        case 'MainGear'
            results.(name).Mass = mainGearMass/nMainGear;
            results.(name).CG = AllGearParts{i}.Position + [0 0 MainGear.Length/3];
        case 'NoseGear'
            results.(name).Mass = noseGearMass/nNoseGear;
            results.(name).CG = AllGearParts{i}.Position + [0 0 NoseGear.Length/3];
    end
end

end
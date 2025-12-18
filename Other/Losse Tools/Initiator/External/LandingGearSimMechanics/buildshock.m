% load required data
polyN = lg.polyN; % 1.35
StrutP1 = lg.StrutP1; % [MPa]
StrutV1 = lg.StrutV1; % [m^3]
StrutCompressedG = lg.StrutCompressedG;
ShockStroke = lg.ShockStroke; % [m]
ShockStaticStroke = lg.ShockStaticStroke; % [m]
StrutPistonArea = lg.StrutPistonArea;
PistonOrificeA = lg.PistonOrificeA;
% length from the ground to the wing connection point at compressed state
PistonL = lg.MinPistonLength;


% general shock dimensions

% PistonDo = sqrt(StrutPistonArea / pi) * 2; % [m]
PistonDo = PistonRo*2;
PistonDi = PistonDo - PistonCylT*2;
PistonRho = SteelRho;
PistonRGB = [0.5 0.5 0.53];

% -- Shock absorber cylinder --
CylinderL = PistonL;
CylinderDi = PistonDo;
CylinderT = PistonCylT;
CylinderDo = CylinderDi + PistonCylT*2;
CylinderRo = CylinderDo / 2;
CylinderRho = SteelRho;
CylinderRGB = SteelRGB;

CylinderLugBaseR = CylinderRo;
CylinderLugPinR = CylinderRo - 0.01;
CylinderLugT = 0.1;

% -- Scissors --
ScissorLugBaseR = CylinderRo *3/16;
ScissorLugBaseW = CylinderRo/2;
ScissorLugPinR = CylinderRo/8;
ScissorLugT = PistonDo/10;

ScissorW = 3 * ScissorLugBaseW;
ScissorH = (PistonL - ShockStroke)/1.5;%8 * ScissorLugBaseW;
ScissorT = ScissorLugBaseR * 2;
ScissorLugPinL = ScissorW * 1.1;

% -- Fork --
ForkLugHoleR = AxleRo;
ForkLugT = 0.04;
ForkRho = SteelRho;
ForkRGB = SteelRGB;

if BogieType == 4
  % special fork that goes around the centre wheel for the 3 wheel axle
  ForkL = TruckRo*2;
  ForkLugSquareH = 0.04;
  ForkLugCurvR = ForkL / 2;
  ForkBaseW = gear.TyreWidth * 1.21 + 2 * ForkLugT;
  ForkLugHoleOffset = TyreR * 1.3; % 30 percent extra height, incl baseT
  ForkBaseT = 0.04;
else
  ForkL = PistonDo * 1.2;
  ForkLugSquareH = 0.08;
  ForkLugCurvR = ForkL / 2;
  ForkBaseW = PistonDo;
  ForkLugHoleOffset = gear.TyreDiameter*0.3; % 30 percent extra height, incl ForkBaseT
  ForkBaseT = 0.04;
end
ForkLugHoleH = ForkLugHoleOffset - ForkBaseT;

if strcmp(selectedType,'Nose') || strcmp(selectedType,'Fuse')
  NoseFuseRotateZ = 90;
else
  NoseFuseRotateZ = 0;
end

% -- Retraction axle / trunnion --
RetractionAxleDi = TrunnionRi*2;
RetractionAxleDo = TrunnionRo*2;
RetractionAxleL = (BogieLength - gear.TyreDiameter/2) / 3;


% -- Cylinder lug --
CylinderLugBaseW = RetractionAxleDo*.55;
MinOverlap = PistonL - ShockStroke;
PistonInitStroke = MinOverlap; % extended position initially

% the top cylinder determines the gear extended length
TopCylinderL = BogieLength - gear.TyreDiameter/2 - (ForkLugHoleH+ForkBaseT) - PistonL - CylinderL + MinOverlap - CylinderLugBaseW;
if TopCylinderL < 0
  if gear.PositionRight(3) + BogieLength - TopCylinderL < lg.MaxGearSparCxxZ
    warning('Gear needs to be connected above spar centre');
    BogieLength = BogieLength -TopCylinderL;
    TopCylinderL = 0.001;
  else
    warning('Gear stroke too long to be placed on wing'); % exceptional
    BogieLength = BogieLength -TopCylinderL;
    TopCylinderL = 0.001;
  end
end
TotalCylinderL = CylinderL + TopCylinderL;

% -- Bracket on retraction axle --
RetractionBracketAngle = 60; % [deg]
RetractionBracketBaseW = RetractionAxleDo * 0.9;
RetractionBracketOffsetPin = RetractionBracketBaseW * 1.5;
RetractionBracketOuterR = RetractionAxleDo / 4;
RetractionBracketPinR = RetractionBracketOuterR / 2;
RetractionBracketT = PistonDo/10;
RetractionBracketOffsetCylinder = 0.2;
RetractionBracketRho = SteelRho;
RetractionBracketRGB = SteelRGB;

% -- Retraction actuator --
RetractionActuatorPistonL = PistonDo*4;
RetractionActuatorInitialStroke = 0.2*RetractionActuatorPistonL;
if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  RetractionBracketAngle = 120; % [deg]
  RetractionBracketBaseW = RetractionAxleDo * 0.6;
  RetractionBracketOffsetPin = RetractionBracketBaseW * 1.5;
  RetractionActuatorInitialStroke = 0.8*RetractionActuatorPistonL;
end
RetractionActuatorPistonDo = PistonDo*0.5;
RetractionActuatorPistonDi = RetractionActuatorPistonDo * 0.8;
RetractionActuatorRho = SteelRho;
RetractionActuatorRGB = SteelRGB;

RetractionActuatorLugBaseW = RetractionBracketOuterR * 2;
RetractionActuatorLugBaseR = RetractionActuatorPistonDo / 2;
RetractionActuatorLugT = RetractionBracketT;

RetractionActuatorPinL = RetractionBracketT * 2 * 1.5;

RetractionActuatorCylinderL = RetractionActuatorPistonL;
RetractionActuatorCylinderDo = RetractionActuatorPistonDo * 1.3;

xRetractionActuator = (RetractionAxleDo / 2 + RetractionBracketOffsetPin) * cosd(RetractionBracketAngle) ...
  + RetractionActuatorPistonL + RetractionActuatorCylinderL - ...
  (1-RetractionActuatorInitialStroke/RetractionActuatorPistonL)*RetractionActuatorPistonL + RetractionActuatorLugBaseW;
yRetractionActuator = - RetractionAxleL / 2 + RetractionBracketOffsetCylinder ...
  + RetractionBracketT / 2 + RetractionActuatorLugT / 2;
zRetractionActuator = (RetractionAxleDo / 2 + RetractionBracketOffsetPin) * sind(RetractionBracketAngle);

if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  zRetractionActuator = -zRetractionActuator;
  RetractionActuatorLugBaseW = RetractionBracketOuterR * 3;
end
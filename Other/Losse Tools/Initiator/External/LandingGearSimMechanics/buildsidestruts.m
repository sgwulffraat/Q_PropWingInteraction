% -- add fixed drag strut --
SideStrutLockStiffness = 1e6*1;
open_system(model{n}) % Open the model

x = 30;
y = 30;
w = 30;
h = 30;
offset = 60;

if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  sys = [model{n} '/WingGear'];
  open_system(sys) % Open the model
  
  pos = [(x+offset*8) y*3.5 (x+offset*8)+w y*3.5+h*2.3];
  add_block('landinggearlib/SideStrut2',[sys '/SideStrut2'], ...
              'Orientation','right', ...
              'Position', pos, ...
              'SideStrutOffsetLinks', 'SideStrutBracketT', ...
              'LockStiffness', 'SideStrutLockStiffness')
  add_line(sys,[270 165; 270 195; 460 195; 460 165; 500 165])
  add_line(sys,[460 165; 460 140; 500 140])
  add_line(sys,[540 165; 600 165; 600 10; 90 10; 90 40])
  add_line(sys,[280 115; 280 90; 460 90; 460 115; 500 115])
elseif strcmp(selectedType,'Wing')
  
  sys = [model{n} '/WingGear/Shock'];
  open_system(sys) % Open the model
  
  pos = [(x+offset*6.5) y*7 (x+offset*6.5)+w y*7+h];
  add_block('landinggearlib/FixedDragStrut',[sys '/FixedDragStrut'], ...
              'Orientation','left', ...
              'Position', pos, ...
              'PistonL', 'DragStrutL', ...
              'PistonDo', 'DragStrutDo', ...
              'PistonDi', 'DragStrutDi', ...
              'PistonRho', 'SteelRho', ...
              'PistonRGB', 'SteelRGB')
  add_line(sys,[390 187; 390 225; 410 225])
end


% -- Lower side strut bracket --
SideStrutBracketBaseW = CylinderDo * 0.9;
SideStrutBracketBaseR = CylinderRo;
SideStrutBracketOffsetPin = SideStrutBracketBaseW / 2;
SideStrutBracketOuterR = SideStrutBracketBaseR / 2;
SideStrutBracketPinR = SideStrutBracketOuterR / 2;
SideStrutBracketT = PistonDo/4;
SideStrutBracketRho = SteelRho;
SideStrutBracketRGB = SteelRGB;

% -- Top side strut bracket --
SideStrutTopBracketBaseW = CylinderDo * 0.5;
SideStrutTopBracketOuterR = SideStrutBracketBaseR / 4;
SideStrutTopBracketPinR = SideStrutTopBracketOuterR / 2;
SideStrutTopBracketT = PistonDo/5;

% set position of side strut brackets
SideStrutBracketRotationZ = 55; % rotation angle about Z of the lower side strut bracket [deg]
if strcmp(selectedType,'Nose')
  SideStrutBracketRotationZ = SideStrutBracketRotationZ + 90;
  SideStrutBracketPosition = 0.3 * TotalCylinderL;
  SideStrutTopBracketPosition = 0.05 * TotalCylinderL;
elseif strcmp(selectedType,'Fuse')
  SideStrutBracketRotationZ = SideStrutBracketRotationZ + 90;
  SideStrutBracketPosition = 0.6 * TotalCylinderL;
  SideStrutTopBracketPosition = 0.2 * TotalCylinderL;
elseif strcmp(selectedType,'Wing')
  SideStrutBracketPosition = 0.9 * TotalCylinderL;
  SideStrutTopBracketPosition = 0.4 * TotalCylinderL;
end


% -- Lower (pin) joint between the main strut and side strut --
SBJointVPinR = SideStrutBracketPinR;
SBJointVPinL = 4*SideStrutBracketPinR;
SBJointHoleOffset = SBJointVPinL;
SBJointHPinR = SBJointVPinR / 2;
SBJointHPinL = SBJointVPinL;
SBJointLugT = PistonDo/10;
SBJointRho = SteelRho;
SBJointRGB = SteelRGB;

% -- Upper (pin) joint between the main strut and side strut --
SBTopJointVPinR = SideStrutBracketPinR / 2;
SBTopJointVPinL = 2*SideStrutBracketPinR;
SBTopJointHoleOffset = SBTopJointVPinL;
SBTopJointHPinR = SBTopJointVPinR / 2;
SBTopJointHPinL = SBTopJointVPinL;
SBTopJointLugT = PistonDo/15;

LinkBaseR = SideStrutBracketPinR * 1.5;
LinkPinL = PistonDo*.8;
LinkPinR = SBJointHPinR;
LinkT = SBJointLugT;
DoubleLinkRho = SteelRho;
DoubleLinkRGB = SteelRGB;

PinRho = SteelRho;
PinRGB = SteelRGB;


SideStrutRho = SteelRho;
SideStrutRGB = SteelRGB;



% -- Drag strut --
DragStrutDo = 0.15;
DragStrutDi = DragStrutDo - gear.Thicknesses(6,selectedBogie)*2;
DragStrutL = sqrt(sum((gear.SStrutCylCxx - gear.DStrutSparCxx).^2)) -  RetractionAxleDo/2;
DragStrutCxx = [0 CylinderDo/2-DragStrutDo/2 (gear.SStrutCylCxx(3)-gear.DStrutSparCxx(3)+CylinderLugBaseW)]; %temp!!
DragStrutRotate = atand((gear.SStrutCylCxx(1) - gear.DStrutSparCxx(1)) / ...
  (gear.DStrutSparCxx(3) - gear.SStrutCylCxx(3)));


% set top position of the side strut on the wing w.r.t. mount main retraction axle
CylinderCentre = [0 -RetractionAxleL/2 0]';

% [x y z] coordinate w.r.t. main retraction axle mount
SideStrutWingFixture = gear.SStrutSparCxx - (gear.PositionRight + [0 0 gear.Length]');
if strcmp(selectedType,'Wing')
  SideStrutWingFixture = [-SideStrutWingFixture(2) -SideStrutWingFixture(1) SideStrutWingFixture(3)]' + CylinderCentre;
elseif strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  SideStrutWingFixture = [SideStrutWingFixture(2) -SideStrutWingFixture(1) SideStrutWingFixture(3)]' + CylinderCentre;
  SideStrutWingFixture2 = gear.DStrutSparCxx - (gear.PositionRight + [0 0 gear.Length]');
  SideStrutWingFixture2 = [-SideStrutWingFixture2(2) SideStrutWingFixture2(1) SideStrutWingFixture2(3)]' + CylinderCentre;
end

% side strut plane rotation point along the retraction axle
SideStrutPlaneRotationPt = CylinderCentre + [0 -0.8*CylinderRo 0]';


% calculate sidestrut dimensions from given endpoints
SideStrutBottomPinFixture(1,1) = (CylinderRo + SideStrutBracketOffsetPin) * cosd(SideStrutBracketRotationZ);
SideStrutBottomPinFixture(2,1) = -(CylinderRo + SideStrutBracketOffsetPin) * sind(SideStrutBracketRotationZ);
SideStrutBottomPinFixture(3,1) = -CylinderLugBaseW - SideStrutBracketPosition;

SideStrutBottomPinFixture = CylinderCentre + SideStrutBottomPinFixture;


% equation of the sidestrut plane
% ref: http://tutorial.math.lamar.edu/Classes/CalcIII/EqnsOfPlanes.aspx
% a*x + b*y + c*z = D
% points on plane: P = SideStrutBottomPinFixture; Q = SideStrutPlaneRotationPt; R = SideStrutTopLinkEnd

% vector from SideStrutBottomPinFixture to CylinderCentre
OQ = SideStrutPlaneRotationPt - SideStrutBottomPinFixture;
% vector from SideStrutBottomPinFixture to SideStrutWingFixture
OP = SideStrutWingFixture - SideStrutBottomPinFixture;
SideStrutPlaneNormal = cross(OQ,OP); % normal = [a b c]'

SideStrutPlaneD = SideStrutPlaneNormal' * SideStrutBottomPinFixture;


% spherical coordinates of the plane with origin SideStrutBottomPinFixture
OQrho = sqrt( sum((OQ).^2) ); % length
SideStrutPlanePhi = acosd( OQ(3) / OQrho ); % inclination
SideStrutPlaneTheta = acosd( OQ(1) / (OQrho * sind(SideStrutPlanePhi)) ); % azimuth

% vector from SideStrutWingFixture to CylinderCentre
PQ = SideStrutPlaneRotationPt - SideStrutWingFixture;
PQrho = sqrt( sum((PQ).^2) );

SideStrutPQPhi = acosd( PQ(3) / PQrho );
SideStrutPQTheta = acosd( PQ(1) / (PQrho * sind(SideStrutPQPhi)) );

% from scaled vector PQ and OQ
SideStrutTopLinkEnd = (SBJointHoleOffset / PQrho) * PQ + SideStrutWingFixture;
SideStrutBottomLinkEnd = (SBJointHoleOffset / OQrho) * OQ + SideStrutBottomPinFixture;
UV = SideStrutTopLinkEnd - SideStrutBottomLinkEnd;
LinkBaseW = sqrt( sum(UV.^2) ) / 2;


% top bracket positioning

SideStrutTopBracketPinFixture(3,1) = -CylinderLugBaseW - SideStrutTopBracketPosition;

% SideStrutTopBracketPinFixture on axis OQ
SideStrutTopBracketPinFixture = (SideStrutTopBracketPinFixture(3) - SideStrutBottomPinFixture(3)) ...
  / OQ(3) * OQ + SideStrutBottomPinFixture;

SideStrutTopBracketRotationZ = atand( (SideStrutTopBracketPinFixture(2) - CylinderCentre(2)) / SideStrutTopBracketPinFixture(1));
if strcmp(selectedType,'Nose')
  SideStrutTopBracketRotationZ = SideStrutTopBracketRotationZ +180;
  LowerLinkBaseW = LinkBaseW * 0.6;
elseif strcmp(selectedType,'Fuse')
  SideStrutTopBracketRotationZ = SideStrutTopBracketRotationZ +180;
  LowerLinkBaseW = LinkBaseW;
else
  LowerLinkBaseW = LinkBaseW;
end
SideStrutTopBracketOffsetPin = sqrt(sum( (SideStrutTopBracketPinFixture(1:2) - CylinderCentre(1:2)).^2 )) - CylinderRo;

if SideStrutTopBracketOffsetPin < SideStrutTopBracketPinR
  warning('myApp:argChk', 'Side strut top bracket goes through cylinder, position brackets differently');
  SideStrutTopBracketOffsetPin = SideStrutTopBracketPinR;
end


% -- Lock link --
SideStrutLockLinkEnd1 = (SBTopJointHoleOffset / OQrho) * OQ + SideStrutTopBracketPinFixture;
% position halfway of sidestrut main links
% SideStrutLockLinkEnd2 = UV / 2 + SideStrutBottomLinkEnd;
SideStrutLockLinkEnd2 = UV * LowerLinkBaseW/(LinkBaseW*2) + SideStrutBottomLinkEnd;

LockLinkBaseW = sqrt( sum((SideStrutLockLinkEnd2 - SideStrutLockLinkEnd1) .^2) ) / 2;
LockLinkBaseR = SideStrutTopBracketPinR * 1.5;
LockLinkPinL = SBJointHPinL;
LockLinkPinR = SBJointHPinR;
LockLinkT = PistonDo/15;


if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  SideStrutPlaneRotationPt2 = CylinderCentre + [0 0.8*CylinderRo 0]';
  
  SideStrutBottomPinFixture2(1,1) = (CylinderRo + SideStrutBracketOffsetPin) * cosd(-SideStrutBracketRotationZ);
  SideStrutBottomPinFixture2(2,1) = -(CylinderRo + SideStrutBracketOffsetPin) * sind(-SideStrutBracketRotationZ);
  SideStrutBottomPinFixture2(3,1) = -CylinderLugBaseW - SideStrutBracketPosition;

  SideStrutBottomPinFixture2 = CylinderCentre + SideStrutBottomPinFixture2;
  OQ2 = SideStrutPlaneRotationPt2 - SideStrutBottomPinFixture2;
  OP2 = SideStrutWingFixture2 - SideStrutBottomPinFixture2;
  SideStrutPlaneNormal2 = cross(OQ2,OP2);
  SideStrutPlaneD2 = SideStrutPlaneNormal2' * SideStrutBottomPinFixture2;

  OQ2rho = sqrt( sum((OQ2).^2) );
  SideStrutPlanePhi2 = acosd( OQ2(3) / OQ2rho );
  SideStrutPlaneTheta2 = acosd( OQ2(1) / (OQ2rho * sind(SideStrutPlanePhi2)) );

  PQ2 = SideStrutPlaneRotationPt2 - SideStrutWingFixture2;
  PQ2rho = sqrt( sum((PQ2).^2) );

  SideStrutPQ2Phi = acosd( PQ2(3) / PQ2rho );
  SideStrutPQ2Theta = acosd( PQ2(1) / (PQ2rho * sind(SideStrutPQ2Phi)) );
  
  SideStrutTopLinkEnd2 = (SBJointHoleOffset / PQ2rho) * PQ2 + SideStrutWingFixture2;
  SideStrutBottomLinkEnd2 = (SBJointHoleOffset / OQ2rho) * OQ2 + SideStrutBottomPinFixture2;
  UV2 = SideStrutTopLinkEnd2 - SideStrutBottomLinkEnd2;
  LinkBaseW2 = sqrt( sum(UV2.^2) ) / 2;

  SideStrutTopBracketPinFixture2(3,1) = -CylinderLugBaseW - SideStrutTopBracketPosition;

  SideStrutTopBracketPinFixture2 = (SideStrutTopBracketPinFixture2(3) - SideStrutBottomPinFixture2(3)) ...
    / OQ2(3) * OQ2 + SideStrutBottomPinFixture2;

  SideStrutTopBracket2RotationZ = atand( (SideStrutTopBracketPinFixture2(2) - CylinderCentre(2)) / SideStrutTopBracketPinFixture2(1));
  SideStrutTopBracket2RotationZ = SideStrutTopBracket2RotationZ +180;
  SideStrutTopBracketOffsetPin2 = sqrt(sum( (SideStrutTopBracketPinFixture2(1:2) - CylinderCentre(1:2)).^2 )) - CylinderRo;

  if SideStrutTopBracketOffsetPin2 < SideStrutTopBracketPinR
    warning('myApp:argChk', 'Side strut top bracket goes through cylinder, position brackets differently');
    SideStrutTopBracketOffsetPin2 = SideStrutTopBracketPinR;
  end

  SideStrutLockLinkEnd12 = (SBTopJointHoleOffset / OQ2rho) * OQ2 + SideStrutTopBracketPinFixture2;
  SideStrutLockLinkEnd22 = UV2 / 2 + SideStrutBottomLinkEnd2;
end

% -- Lock actuator --
LockActuatorTopPosition = 0.6*LowerLinkBaseW; % along the link [m]
LockActuatorBottomPosition = LockLinkBaseW/4; % along the link [m]
LockActuatorPistonL = LockLinkBaseW/1.5;
LockActuatorInitialStroke = 0;
LockActuatorPistonDo = SideStrutBracketT * 0.8;
LockActuatorPistonDi = LockActuatorPistonDo * 0.8;
LockActuatorRho = SteelRho;
LockActuatorRGB = SteelRGB;

LockActuatorLugBaseW = LockLinkBaseR * 2;
LockActuatorLugBaseR = LockLinkBaseR;
LockActuatorLugT = LockLinkT;

LockActuatorPinR = LockActuatorPistonDo/6;
LockActuatorPinL = SBTopJointHPinL;

LockActuatorCylinderL = LockActuatorPistonL;
LockActuatorCylinderDo = SideStrutBracketT;
LockSign = 1;

if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  LockActuatorTopPosition = 0.9*LowerLinkBaseW;
  LockActuatorBottomPosition = LockLinkBaseW/1.5;
  LockActuatorPistonL = LockLinkBaseW;
  LockActuatorCylinderL = LockActuatorPistonL;
  LockSign = -1;
end
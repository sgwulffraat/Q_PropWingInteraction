% BUILDSIMMECHANICSMODEL  Build a simmechanics landing gear kinematic model
%  and analyse the model for dynamic load cases

tic

g = 9.80665;
xpres = 145.0377438; % MPa to psi
xinch = 1 / 0.0254; % meter to inch

% structure material LESCALLOY 300M VAC ARC ultra high strength steel
SteelRho = 7833; % [kg/m^3] (0.283 lbs/in^3)
SteelRGB = [0.9 0.93 0.9];


% --- find bogie configuration, from PositionLandingGear module ---
FeasibleBogies = lg.FeasibleBogies;
NFeasibleBogies = size(FeasibleBogies,2);
if NFeasibleBogies > 1
  disp(['There are ' num2str(NFeasibleBogies) ' different bogies, a different one can be selected'])
end

if strcmp(selectedType,'Nose')
  gear = lg.NoseGear;
elseif strcmp(selectedType,'Wing')
  gear = lg.WingGear;
elseif strcmp(selectedType,'Fuse')
  gear = lg.FuseGear;
end

if size(gear.Type,1)
  selectedBogie = 1;
elseif ~selectedBogie
  selectedBogie = lg.MinNWheelsSolution;
end

if any(isnan(gear.Thicknesses))
  warning('Structural thickness results incomplete')
end

BogieType = gear.Type(selectedBogie);
BogieLength = gear.Length;
NWheelsPerStrut = gear.NWheels(selectedBogie);
NRows = gear.NRows(selectedBogie);
NWheelsPerRow = gear.NWheelsPerRow(selectedBogie);
bogie_tt = gear.TyreTrack(selectedBogie);
bogie_wb = gear.WheelBase(selectedBogie);
RetractionAngle = gear.RetractionAngle(selectedBogie);
if strcmp(selectedType,'Nose')  || strcmp(selectedType,'Fuse')
  RetractionAngle = - RetractionAngle;
end
if any(gear.Position), gear.PositionRight = gear.Position; end
if ~any(gear.TyreWidth)
  gear.TyreWidth = lg.TyreWidth(selectedBogie);
  gear.TyreDiameter = lg.TyreDiameter(selectedBogie);
  gear.TyreWeight = lg.TyreWeight(selectedBogie);
  gear.RimWidth = lg.RimWidth(selectedBogie);
  gear.RimDiameter = lg.RimDiameter(selectedBogie);
  gear.RimWeight = lg.RimWeight(selectedBogie);
end

% structural radii and thicknesses
AxleRi = gear.InnerR(1,selectedBogie);
AxleRo = AxleRi + gear.Thicknesses(1,selectedBogie);
TruckRi = gear.InnerR(2,selectedBogie);
TruckRo = TruckRi + gear.Thicknesses(2,selectedBogie);
PistonRo = gear.InnerR(3,selectedBogie);
PistonCylT = gear.Thicknesses(3,selectedBogie);
TrunnionRi = gear.InnerR(4,selectedBogie);
TrunnionRo = TrunnionRi + gear.Thicknesses(4,selectedBogie);

% ground settings
GroundWidth = 5;
GravityPerWheel = -2 * g / NWheelsPerStrut;
Omegaspinup = Omegaspinup .* (lg.ApproachSpeed / (gear.TyreDiameter/2));

% % ground steering settings
% % slip angle input
time = 0:5:25;
slipangle = 0 / 180 * pi;
slip = timeseries([0 0 slipangle slipangle 0 0],time);
yawvel = timeseries([0 slipangle/5 slipangle/5 slipangle/5 slipangle/5 0],time);
Vcx = 0;


if NRows == 1
  XPositions = zeros(1, NWheelsPerRow);
else
  ColXPositions = (0:(NRows-1))' .* (bogie_wb / (NRows - 1));
  XPositions = repmat(ColXPositions, 1, NWheelsPerRow);
end
wheels_x = XPositions - mean(XPositions(:,1));
RowYPositions = (0:(NWheelsPerRow-1)) .* (bogie_tt / (NWheelsPerRow - 1));
YPositions = repmat(RowYPositions, NRows, 1);
wheels_y = YPositions - mean(YPositions(1,:));


% --- end find bogie configuration, from PositionLandingGear module ---
% static load on one main landing gear strut with cg aft and at MRM [N]
% StrutStaticLoad = lg.MRM * lg.LoadCGaft / lg.NumStruts * g;
% StrutImpactLandingLoad = lg.LandingLoadFactor * lg.MLM * lg.LoadCGaft / lg.NumStruts * g;
% TyreStaticLoad = lg.MRM * lg.LoadCGaft / lg.TotalNWheelsFeasible(selectedBogie) * g;
% TyreLandingLoad = lg.LandingLoadFactor * lg.MLM / lg.TotalNWheelsFeasible(selectedBogie) * g;

% Dynamic ground load, assuming L = W, 10 fps downward velocity and force per strut [% MLM]: 
% source: P.R. Kraus, An Analytical Approach to Landing Gear Weight Estimation
% K = 1; % = Lift / Weight
% theta = 0;
% FVertGroundReaction = (1/32.17 * (10)^2 + (1-K)*lg.ShockStroke) / (lg.ShockEfficiency * lg.ShockStroke * xinch * 100);
% NVertGroundReaction = ((10)^2 / 32.17+ (1-K)*lg.ShockStroke*cosd(theta)*xinch) / (lg.ShockEfficiency * lg.ShockStroke*cosd(theta) * xinch);

if strcmp(selectedType,'Nose')
  StrutLandingLoad = lg.MLM*gear.LoadCGfwd*g / 2;
elseif strcmp(selectedType,'Wing') || strcmp(selectedType,'Fuse')
  StrutLandingLoad = lg.MLM*lg.LoadCGaft*g / lg.NumStruts / NWheelsPerStrut;
end
% (kg*m/s^2 / (m/s^2) * (m/s)^2 + kg*m/s^2 * m) / m = kg
% N = kg * m/s^2
% (lbf / (ft/s^2) * (ft/s)^2 + lbf * in) / in = lb

% tyre spring damper model K;C from TNO_aircraft_H40x14
VERTICAL_STIFFNESS       = 1.7e6;
VERTICAL_DAMPING         = 500;

% --- perform simulations ---
nsims = 3;
results= cell(1,nsims);
for n = 1:nsims
  % -- Shock absorber --
  buildshock

  % -- Side strut and drag strut --
  buildsidestruts

  % -- Truck with axles, tyres and wheels --
  buildtruck


  simout = sim(model{n},'StopTime',num2str(time2(n)));
  results{n}.stroke = get(simout,'stroke');
  results{n}.shockvel = get(simout,'shockvel');
  results{n}.shockforce = get(simout,'shockforce');
  results{n}.actstroke = get(simout,'actstroke');
  results{n}.actforce = get(simout,'actforce');
  results{n}.retractangle = get(simout,'retractangle');
% % tyre results can only obtained by setting output goto links to global
% results{n}.tyreF = get(simout,'tyreF');
% results{n}.tyreZ = get(simout,'tyreZ');
% results{n}.tyreVz = get(simout,'tyreVz');
% results{n}.tyreFx = get(simout,'tyreFx');
% results{n}.tyreFy = get(simout,'tyreFy');
% results{n}.tyreMx = get(simout,'tyreMx');
% results{n}.tyreMy = get(simout,'tyreMy');
% results{n}.tyreMz = get(simout,'tyreMz');
% results{n}.tyreOmega = get(simout,'tyreOmega');

  close_system(sys,0)
  close_system(model{n},0)
end

% figure(1)
% % plot(shockforce)
% plot(shockforce.Time(1:10:end),shockforce.Data(1:10:end))
% ylabel('shock force (N)');
% figure(2)
% % plot(stroke)
% plot(stroke.Time(1:10:end),stroke.Data(1:10:end))
% ylabel('shock stroke (m)');
% figure(3)
% % plot(shockvel)
% plot(shockvel.Time(1:10:end),shockvel.Data(1:10:end))
% ylabel('shock velocity (m/s)');
% 
% ground handling plots
% figure(4)
% % plot(tyreF)
% plot(tyreF.Time(1:10:end),tyreF.Data(1:10:end))
% ylabel('tyre force (N)');
% figure(5)
% tyreZ.Data = tyreZ.Data - gear.TyreDiameter/2;
% plot(tyreZ)
% ylabel('tyre z position (m)');
% figure(6)
% % plot(tyreVz)
% plot(tyreVz.Time(1:10:end),tyreVz.Data(1:10:end))
% ylabel('tyre z-velocity (m/s)');
% figure(7)
% plot(tyreFx)
% ylabel('tyre Fx (N)');
% figure(8)
% plot(tyreFy)
% ylabel('tyre Fy (N)');
% figure(9)
% plot(tyreMx)
% ylabel('tyre Mx (Nm)');
% figure(11)
% plot(tyreMy)
% ylabel('tyre My (Nm)');
% figure(11)
% plot(tyreMz)
% ylabel('tyre Mz (Nm)');
% figure(12)
% % plot(tyreOmega)
% plot(tyreOmega.Time(1:10:end),tyreOmega.Data(1:10:end))
% ylabel('tyre rotational velocity (rad/s)');

% figure(13)
% plot(actstroke.Data(1:2:end),actforce.Data(1:2:end))
% xlabel('retraction actuator stroke (m)');
% ylabel('retraction actuator force (N)');
% figure(14)
% plot(retractangle)
% ylabel('retraction angle (deg)');
% figure(15)
% plot(actforce)
% ylabel('actuator force (N)');
% figure(16)
% plot(actstroke)
% ylabel('actuator stroke (m)');


toc
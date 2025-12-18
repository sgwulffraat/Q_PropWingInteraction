function getLandingGearWeight(obj)
% structure material LESCALLOY 300M VAC ARC ultra high strength steel
E = 203e9; % [Pa] (29.5e6 psi)
sigmaUlt = 2013e6; % [Pa] (292e3 psi)
sigmaYield = 1682e6; % [Pa] (244e3 psi)
rho = 7833; % [kg/m^3] (0.283 lbs/in^3)

% general settings
SF = 1.5; % safety factor
plotresults = false;
MaxStressToStressError = 0.01;
g = Atmosphere(0).Gravity;
% If the input file is a Gabriel concept landing gear only the weight of
% the strut, trunnion and side struts is used
GabrielConcept = obj.ModuleInput.GabrielConcept;

% get results
MRM = WR.HarmonicMission.MRM;
MLM = WR.HarmonicMission.MLM;
Nstruts = obj.ModuleInput.NumStruts;
ShockEfficiency = obj.Results.MainGear.ShockEfficiency;
ShockStroke = obj.Results.MainGear.ShockStroke;
% Dynamic ground load factor, assuming L = W, 10 fps downward velocity and force per strut [% MLM]: 
% source: P.R. Kraus, An Analytical Approach to Landing Gear Weight Estimation
K = 0; % = lift / weight
xinch = 1 / 0.0254; % meter to inch
NVertGroundReaction = ((10)^2 / 32.17 + (1-K)*ShockStroke*xinch) / (ShockEfficiency * ShockStroke * xinch);
theta = obj.Results.thetaLOF; % landing angle
NAngGroundReaction = ((10)^2 / 32.17+ (1-K)*ShockStroke*cosd(theta)*xinch) / (ShockEfficiency * ShockStroke*cosd(theta) * xinch);

MinNWheelsSolution = obj.Results.MainGear.MinNWheelsSolution;
if Nstruts > 2
  NGearGroups = 3;
else
  NGearGroups = 2;
end

% for all main gear bogies
NMainGearGroups = ones(NGearGroups-1,1);
TyreDiameter(2:NGearGroups,:) = NMainGearGroups * obj.Results.MainGear.TyreDiameter';
TyreWeight(2:NGearGroups,:) = NMainGearGroups * obj.Results.MainGear.TyreWeight';
RimWeight(2:NGearGroups,:) = NMainGearGroups * obj.Results.MainGear.RimWeight';
BrakeWeight(2:NGearGroups,:) = NMainGearGroups * obj.Results.MainGear.BrakeWeight';
StrutPistonArea(2:NGearGroups,:) = NMainGearGroups * obj.Results.MainGear.StrutPistonArea'; % [m2]

% for fuselage main gear bogies
if Nstruts > 2
  NStrutsPerGroup(3,1) = Nstruts - 2;
  BogieNWheels(3,:) = obj.Results.MainGear.FuseBogieNWheels;
  BogiePcntLoad(3,:) = obj.Results.MainGear.FuseBogiePcntLoad;
  BogieTypes(3,:) = obj.Results.MainGear.FuseBogieType;
  NBogieTypes(3,:) = size(BogieTypes(3,:),2);
  BogieTyreTrack(3,:) = obj.Results.MainGear.FuseBogieTyreTrack;
  BogieWheelBase(3,:) = obj.Results.MainGear.FuseBogieWheelBase;
  BogieLength(3,:) = obj.Results.MainGear.FuseBogieLength;
  BogiePositionRight(3,:) = obj.Results.MainGear.FuseBogiePositionRight;
  BogieSStrutCylCxx(3,:) = obj.Results.MainGear.FuseBogieSStrutCylCxx;
  BogieSStrutSparCxx(3,:) = obj.Results.MainGear.FuseBogieSStrutSparCxx;
  BogieDStrutSparCxx(3,:) = obj.Results.MainGear.FuseBogieDStrutSparCxx;
end

% for wing main gear bogies
BogieNWheels(2,:) = obj.Results.MainGear.WingBogieNWheels;
NStrutsPerGroup(2,1) = 2;
BogiePcntLoad(2,:) = obj.Results.MainGear.WingBogiePcntLoad;
BogieTypes(2,:) = obj.Results.MainGear.WingBogieType;
NBogieTypes(2,:) = size(BogieTypes(2,:),2);
BogieTyreTrack(2,:) = obj.Results.MainGear.WingBogieTyreTrack;
BogieWheelBase(2,:) = obj.Results.MainGear.WingBogieWheelBase;
BogieLength(2,:) = obj.Results.MainGear.WingBogieLength;
BogiePositionRight(2,:) = obj.Results.MainGear.WingBogiePositionRight;
BogieSStrutCylCxx(2,:) = obj.Results.MainGear.WingBogieSStrutCylCxx;
BogieSStrutSparCxx(2,:) = obj.Results.MainGear.WingBogieSStrutSparCxx;
BogieDStrutSparCxx(2,:) =  obj.Results.MainGear.WingBogieDStrutSparCxx;

% for nose gear bogie
StrutPistonArea(1,:) = obj.Results.NoseGear.StrutPistonArea;
TyreWeight(1,:) = obj.Results.NoseGear.TyreWeight;
RimWeight(1,:) = obj.Results.NoseGear.RimWeight;
BrakeWeight(1,:) = 0;
BogieNWheels(1,:) = obj.Results.NoseGear.NWheels;
NStrutsPerGroup(1,1) = 1;
BogiePcntLoad(1,:) = obj.Results.NoseGear.LoadCGaft;
BogieTypes(1,:) = obj.Results.NoseGear.Type;
NBogieTypes(1,:) = 1;
BogieTyreTrack(1,:) = obj.Results.NoseGear.TyreTrack;
BogieWheelBase(1,:) = 0;
BogieLength(1,:) = obj.Results.NoseGear.Length;
BogiePositionRight(1,:) = obj.Results.NoseGear.Position;
BogieSStrutCylCxx(1,:) = obj.Results.NoseGear.SStrutCylCxx;
BogieSStrutSparCxx(1,:) = obj.Results.NoseGear.SStrutSparCxx;
BogieDStrutSparCxx(1,:) =  obj.Results.NoseGear.DStrutSparCxx;

% calculate/set other dimensions
% using top of right bogie as origin with y inboard, x in V, z up direction
ref = BogiePositionRight + BogieLength * [0 0 1];
refxyz = ones(NGearGroups,1) * [-1 -1 1];
StrutSparCxx = zeros(NGearGroups,3);
BogieSStrutCylCxx = (BogieSStrutCylCxx - ref)  .* refxyz;
BogieSStrutSparCxx = (BogieSStrutSparCxx - ref) .* refxyz;
BogieDStrutSparCxx = (BogieDStrutSparCxx - ref) .* refxyz;

PistonRo = sqrt(StrutPistonArea / pi);
% 4.75 * 0.0254 / 2; % [m] from the wheel hub inner diameter, src goodrich
% assuming bigger radius, since most axles tapered
% source Airbus A380 presentation p.11
AxleRi = 0.4*PistonRo;
TruckRo = PistonRo;
PistonCylRi = PistonRo;
TrunnionRo = PistonCylRi*1.15;
Radii = [AxleRi TruckRo PistonCylRi TrunnionRo];

% distance drag and side strut from top bogie
zs = StrutSparCxx(:,3) - BogieSStrutCylCxx(:,3);

% width, height and length of side and drag strut
SideStrutW = 0.15;
SideStrutH = 0.15;
SideStrutL = sqrt(sum((BogieSStrutCylCxx-BogieSStrutSparCxx).^2,2));
DragStrutW = SideStrutW;
DragStrutH = SideStrutH;
DragStrutL = sqrt(sum((BogieSStrutCylCxx-BogieDStrutSparCxx).^2,2));

% spherical coordinates side and drag strut force, assuming:
% drag in 2nd quadrant and side strut in 3rd quadrant for fuse + nose
% drag in 1st quadrant and side strut in 1st quadrant for wing
delta = abs(BogieSStrutCylCxx - BogieSStrutSparCxx);
thetaside = acosd(delta(:,3)./SideStrutL); % deg
phiside(:,1) = 180 - atand(delta(:,2)./delta(:,1));
phiside(2,1) = atand(delta(2,2)/delta(2,1));

delta = abs(BogieSStrutCylCxx - BogieDStrutSparCxx);
thetadrag = acosd(delta(:,3)./SideStrutL);
phidrag(:,1) = 180 + atand(delta(:,2)./delta(:,1));
phidrag(2,1) = atand(delta(2,2)/delta(2,1));

Thicknesses = zeros(6,NBogieTypes(2),NGearGroups);
TotalWeights = zeros(6,NBogieTypes(2),NGearGroups);
TotalStrucWeight = zeros(NGearGroups,NBogieTypes(2));
for h = 1:NGearGroups  % for nose, wing and fuse gear bogie
  Weight = zeros(6,1);
  tMins = zeros(6,3);
  
  for i = 1:NBogieTypes(h)
    BogieType = BogieTypes(h,i);

    % bogie structure dimensions
    AxleL = BogieTyreTrack(h,i);
    TruckL = BogieWheelBase(h,i);
    tyreR = TyreDiameter(h,i) / 2;
    PistonCylL = BogieLength(h) - tyreR;
    TrunnionL = PistonCylL/2; % between rear and aux spar
    TubeL = [AxleL TruckL PistonCylL TrunnionL];

    % load axle ends in x y z for point [h;i;k;l]
    tyreStaticLoad = BogiePcntLoad(h,i) .* MRM*g ./ NStrutsPerGroup(h) ./ BogieNWheels(h,i); % [N]
    NLoadCases = 8*2; % 8 load cases for both left and right gear
    F = zeros(1,3,NLoadCases/2);

    % static loads
    Vm = tyreStaticLoad;
    F(:,:,1) = [0 0 Vm];
    
    Ncg = NVertGroundReaction + 1; % load factor at cg
    tyreLandingLoad =  Ncg * MLM * g ./ NStrutsPerGroup(h) ./ BogieNWheels(h,i); % [N]

    % three point landing at 10 fps
    Vm = tyreLandingLoad .* BogiePcntLoad(h,i);
    F(:,:,2) = [-0.8*Vm 0 Vm];

    % one wheel landing at 10 fps
    F(:,:,3) = [0 0 Vm];

    % tail down landing at 10 fps
    tyreLandingLoadAng =  (NAngGroundReaction+1) * MLM * g ./ NStrutsPerGroup(h) ./ BogieNWheels(h,i);
    Vm = tyreLandingLoadAng * cosd(theta) + 0.8*tyreLandingLoadAng * sind(theta);
    Dm = tyreLandingLoadAng * sind(theta) - 0.8*tyreLandingLoadAng * cosd(theta);
    F(:,:,4) = [-0.8*Vm 0 Vm];
    F(:,:,4) = [Dm 0 Vm];

    % lateral drift landing (right bogie)
    Vm = tyreLandingLoad .* BogiePcntLoad(h,i);
    F(:,:,5) = [0 0.8*Vm Vm];

    % braked roll
    Vm = tyreStaticLoad;
    Dm = -0.8*Vm;
    if h == 1
      Vm = tyreStaticLoad / BogiePcntLoad(h,i) * obj.Results.NoseGear.LoadMaxBraking;
      Dm = 0;
    end
    F(:,:,6) = [Dm 0 Vm];

    Vm = tyreStaticLoad;
    % turning
    F(:,:,7) = [0 0.5*Vm Vm];

    % pivoting
    F(:,:,8) = [-0.8*Vm 0 Vm];

    % nose gear load cases
    if h == 1
      F(:,:,3:5) = 0;
    end
    Ftotal = repmat(F,6,1,1);

    if BogieType == 1
      Ftotal(1:2,:,:) = 0;
      Ftotal(4:6,:,:) = 0;
      NAxles = 1;
      ithTyre = 3;
    elseif BogieType == 2
      Ftotal(1:2,:,:) = 0;
      Ftotal(5:6,:,:) = 0;
      NAxles = 1;
      ithTyre = 3;
    elseif BogieType == 3
      Ftotal(2,:,:) = 0;
      Ftotal(4:6,:,:) = 0;
      NAxles = 2;
      ithTyre = 1;
    elseif BogieType == 4
      Ftotal(1:2,:,:) = 0;
      Ftotal(3:4,:,:) = 1.5*Ftotal(3:4,:,:);
      Ftotal(5:6,:,:) = 0;
      NAxles = 1;
      ithTyre = 3;
    elseif BogieType == 5
      Ftotal(3:4,:,:) = 0;
      NAxles = 2;
      ithTyre = 1;
    elseif BogieType == 6
      Ftotal(1:2,:,:) = 0;
      Ftotal(3:4,:,:) = 2*Ftotal(3:4,:,:);
      Ftotal(5:6,:,:) = 0;
      NAxles = 1;
      ithTyre = 1;
    elseif BogieType == 7
      NAxles = 3;
      ithTyre = 1;
    elseif BogieType == 8
      Ftotal = 2*Ftotal;
      Ftotal(3:4,:,:) = 0;
      NAxles = 2;
      ithTyre = 1;
    end

    sigma = zeros(4,NLoadCases);
    tau = zeros(4,NLoadCases);
    tMin = zeros(6,NLoadCases);

    for j = 1:NLoadCases
      if mod(j,2) == 0  % even: right gear loading
        F = Ftotal(:,:,round(j/2));
      else              % left gear loading
        F = Ftotal(:,:,round(j/2));
        F(:,2) = -F(:,2);
      end

      if j == 9  % left gear lateral drift asymmetrical loading
        F(:,2) = F(:,2) * 3/4;
      end

      tyreHubTorque = F(:,2) * tyreR;

      % moment axle ends at point [h;i;k;l]
      % assuming only moment in x-dir at axle ends
      Cx(:,1) = 0 *tyreHubTorque;


      % -- Axle --

      L = TubeL(1)/2;
      Ri = Radii(h,1);

      Rg = F(1,:) + F(2,:);
      Rf = F(3,:) + F(4,:);
      Rj = F(5,:) + F(6,:);

      % - in yz-plane -
      
      % sum of moments at f in yz-plane
      Mfx = -Cx(4,1) - Cx(3,1) - F(3,3)*L + F(4,3)*L;
      
      % sum of moments at g
      Mgx = -Cx(2,1) - Cx(1,1) - F(1,3)*L + F(2,3)*L;
      
      yp = 0:0.01:2*L; % x' in axial direction
      y1ih = yp(yp<=L);
      y2ih = yp(yp>=L);

      wpp1 = -Cx(ithTyre+1,1) + F(ithTyre+1,3)*y1ih;
      if ithTyre == 3
        wpp2 = -Cx(ithTyre+1,1) + F(ithTyre+1,3)*y2ih - Mfx - Rf(3)*(y2ih-L);
      else
        wpp2 = -Cx(ithTyre+1,1) + F(ithTyre+1,3)*y2ih - Mgx - Rg(3)*(y2ih-L);
      end

      % sum of moments at f in xz-plane: Mfy = 0
      
      % - in xy-plane -

      % sum of moments at f in xy-plane
      Mfz = F(4,1)*L - F(3,1)*L;
      % sum of moments at g in xy-plane
      Mgz = F(2,1)*L - F(1,1)*L;

      upp1 = F(ithTyre+1,1)*y1ih;
      if ithTyre == 3
        upp2 = F(ithTyre+1,1)*y2ih + Mfz - Rf(1)*(y2ih-L);
      else
        upp2 = F(ithTyre+1,1)*y2ih + Mgz - Rg(1)*(y2ih-L);
      end

      % maximum normal stress due to bending and axial force
      if abs(wpp1(end)) > abs(wpp2(1))
        Mx = wpp1(end); % at G
      else
        Mx = wpp2(1);
      end
      if abs(upp1(end)) > abs(upp2(1))
        Mz = upp1(end);
      else
        Mz = upp2(1);
      end

      N = Rg(2);

      % shear stress due to torsion and shear forces
      T = 0; % [Nm]
      Sx = Rg(1);
      Sz = Rg(3);

      accuracy = 1;
      t = 0.001;
      while accuracy > MaxStressToStressError
        Ro = Ri+t;
        if t > Ro
          error('impossible t value');
        end

        sigmas(1,1) = N/(pi*(Ro^2-Ri^2)) + Ro*sqrt(Mx^2+Mz^2) / (pi/4*(Ro^4-Ri^4));
        tau_xs(1,1) = 2/(pi*(Ro^4-Ri^4)) * ( T*Ro + (4*(Ro^3-Ri^3)*sqrt(Sx^2+Sz^2)) / (3*(Ro-Ri)) );

        % sigma = [axial yield, max shear stress theory or Mises yield criterion]
        sigmas(1,2) = tau_xs(1,1)*2;
        sigmas(1,3) = sqrt(sigmas(1,1)^2 + 3*tau_xs(1,1)^2);
        sigmaSF = SF * max(sigmas(1,:));
        accuracy = abs(sigmaSF - sigmaYield)/sigmaYield;
        t = sigmaSF/sigmaYield * t;
      end

      tMins(1,:) = SF*sigmas(1,:)/sigmaYield * t;
      Weight(1,j) = rho * pi*(Ro^2-Ri^2) * TubeL(1); % [kg]

      % -- truck beam --

      Ro = Radii(h,2);
      W = TubeL(2)/2;

      % sum of moments at g in xz-plane: Mgy = 0

      % sum of moments at j in yz-plane
      Mjx = -Cx(6,1) - Cx(5,1) - F(5,3)*L + F(6,3)*L;
      % sum of moments at j in xz-plane: Mjy = 0
      % sum of moments at j in xy-plane
      Mjz = F(6,1)*L - F(5,1)*L;

      % at cut between piston and truck
      % sum of forces at f
      Rf = Rg + Rf + Rj;
      % sum of moments at f in yz-plane
      Mfx = Mgx + Mfx + Mjx;
      % sum of moments at f in xz-plane
      Mfy = Rj(3)*W - Rg(3)*W;

      % sum of moments at f in xy-plane
      Mfz = Mgz + Mfz + Mjz - Rj(2)*W + Rg(2)*W;
        
      % - in xz plane -
      xp = 0:0.01:2*W; % x' in axial direction

      % x1 = xp(xp<=W);
      x2 = xp(xp>=W);

      % wpp1 = Rg(3)*x1;
      wpp2 = Rg(3)*x2 - Rf(3)*(x2-W) + Mfy;

      % - in xy-plane -
      % vpp1 = -Mgz + Rg(2)*x1;
      vpp2 = Mgz + Rg(2)*x2 - Rf(2)*(x2-W) - Mfz;


      % maximum normal stress due to bending and axial force
      My = wpp2(1); % at point F
      Mz = vpp2(1);
      N = Rf(1);

      % shear stress due to torsion and shear forces
      T = Mfx; % [Nm]
      Sy = Rf(2);
      Sz = Rf(3);

      accuracy = 1;
      t = 0.001;
      while accuracy > MaxStressToStressError
        Ri = Ro-t;
        if t > Ro
          error('impossible t value');
        end

        sigmas(2,1) = N/(pi*(Ro^2-Ri^2)) + Ro*sqrt(My^2+Mz^2) / (pi/4*(Ro^4-Ri^4));
        tau_xs(2,1) = 2/(pi*(Ro^4-Ri^4)) * ( T*Ro + (4*(Ro^3-Ri^3)*sqrt(Sy^2+Sz^2)) / (3*t) );

        % axial yield, max shear stress theory or Mises yield criterion
        sigmas(2,2) = tau_xs(2,1)*2;
        sigmas(2,3) = sqrt(sigmas(2,1)^2 + 3*tau_xs(2,1)^2);
        sigmaSF = SF * max(sigmas(2,:));

        accuracy = abs(sigmaSF - sigmaYield)/sigmaYield;
        t = sigmaSF/sigmaYield * t;
      end

      tMins(2,:) = SF*sigmas(2,:)/sigmaYield * t;
      Weight(2,j) = rho * pi*(Ro^2-Ri^2) * TubeL(2); % [kg]


      % - side struts -

      % spherical coords side and drag strut force
      std = sind(thetadrag(h));
      ctd = cosd(thetadrag(h));
      sts = sind(thetaside(h));
      cts = cosd(thetaside(h));
      cpd = cosd(phidrag(h));
      spd = sind(phidrag(h));
      cps = cosd(phiside(h));
      sps = sind(phiside(h));

      t = 0.001; % initial
      ws = SideStrutW;
      hs = SideStrutH;
      As = (2*ws + hs)*t;

      wd = DragStrutW;
      hd = DragStrutH;
      Ad = (2*wd + hd)*t;

      % in yz-plane
      as_yz = atand(cts/(sts*sps));
      ad_yz = atand(ctd/(std*spd));
      SideStrutL_yz = sqrt((SideStrutL(h)*cts)^2+(SideStrutL(h)*sts*sps)^2);
      DragStrutL_yz = sqrt((DragStrutL(h)*ctd)^2+(DragStrutL(h)*std*spd)^2);

      % in xz-plane
      as_xz = atand(cts/(sts*cps));
      ad_xz = atand(ctd/(std*cpd));
      SideStrutL_xz = sqrt((SideStrutL(h)*cts)^2+(SideStrutL(h)*sts*cps)^2);
      DragStrutL_xz = sqrt((DragStrutL(h)*ctd)^2+(DragStrutL(h)*std*cpd)^2);

      % PistonCyl tube dimensions
      H = TubeL(3);

      for k = 1:2
        % deflection in y, from sum of moments at b in yz-plane
        ydmax = (Rf(2)*H + Mfx) / (E*Ad/DragStrutL_yz*cosd(ad_yz)*zs(h) ...
                                 + E*As/SideStrutL_yz*cosd(as_yz)*zs(h));

        % deflection in x, from sum of moments at b in xz plane
        xdmax = (Rf(1)*(zs(h)/3-H) + Mfy) / (-(E*Ad/DragStrutL(h)*cosd(ad_xz))*(zs(h)*4/3) -(E*As/SideStrutL(h)*cosd(as_xz))*(zs(h)*4/3));

        % deflection in z is negligible

        deltamax = sqrt(xdmax^2+ydmax^2);

        SideStrutCylCxx2 = BogieSStrutCylCxx(h,:) + [xdmax ydmax 0];
        SideStrutL2 = sqrt(sum((SideStrutCylCxx2-BogieSStrutSparCxx(h,:)).^2));
        if SideStrutL2 > SideStrutL(h)  % tension
          deltamax = -deltamax;
        end

        Fs = E*As/SideStrutL(h)*deltamax;
        Fd = E*Ad/DragStrutL(h)*deltamax;

        if k == 1 && deltamax ~= 0  % size the struts
          if Fs > 0 % compression: thickness from buckling criterion
            tMins(5,1) = Fs*SideStrutL(h)^2 / (pi^2*E*(ws/2 + hs/12)*hs^2);
          else % from yield criterion
            tMins(5,1) = -Fs/ (sigmaYield * (2*ws+hs));
          end

          if Fd > 0 % compression: thickness from buckling criterion
            tMins(6,1) = Fd*DragStrutL(h)^2 / (pi^2*E*(wd/2 + hd/12)*hd^2);
          else % from yield criterion
            tMins(6,1) = -Fd/ (sigmaYield * (2*wd+hd));
          end
          As = (2*ws + hs)*tMins(5,1);
          Ad = (2*wd + hd)*tMins(6,1);
        end
      end

      Fsx = Fs*sts*cps;
      Fsy = Fs*sts*sps;
      Fsz = Fs*cts;

      Fdx = Fd*std*cpd;
      Fdy = Fd*std*spd;
      Fdz = Fd*ctd;

      Weight(5,j) = rho * As * SideStrutL(h); % [kg]
      Weight(6,j) = rho * Ad * DragStrutL(h); % [kg]

      % - piston cylinder -

      H = TubeL(3);
      Ri = Radii(h,3);
      Tubet = 0.01; % initial

      % sum of moments at b in yz plane
      Mbx = 0;

      Rb = Rf - [Fdx Fdy Fdz] - [Fsx Fsy Fsz];

      % from sum of moments at f in xz-plane
      Mby = Mfy - (Fdx+Fsx)*(H-zs(h)) - Rb(1)*H;

      % sum of moments at b in xy-plane
      Mbz = Mfz;

      zp = 0:0.01:H; % x' in axial direction
      z1bf = zp(zp<=zs(h));
      z2bf = zp(zp>=zs(h));

      if F(3:4,:) == 0  % pin joint at f
        Mfy = 0;
      end

      % - in xz-plane -

      upp1 = -Mby - Rb(1)*z1bf;
      upp2 = -Mby - Rb(1)*z2bf - (Fdx + Fsx)*(z2bf-zs(h));

      % - in yz-plane -

      % maximum normal stress due to bending and axial force, at B
      My = upp2(1);
      Mx = 0;
      N = Rb(3);

      % shear stress due to torsion and shear forces
      T = Mbz; % [Nm]
      Sy = Rb(2);
      Sx = Rb(3);

      accuracy = 1;
      while accuracy > MaxStressToStressError
        Ro = Ri+Tubet;
        if Tubet > Ro
          error('impossible t value');
        end

        sigmas(3,1) = N/(pi*(Ro^2-Ri^2)) + Ro*sqrt(My^2+Mx^2) / (pi/4*(Ro^4-Ri^4));
        tau_xs(3,1) = 2/(pi*(Ro^4-Ri^4)) * ( T*Ro + (4*(Ro^3-Ri^3)*sqrt(Sy^2+Sx^2)) / (3*Tubet) );

        % axial yield, max shear stress theory or Mises yield criterion
        sigmas(3,2) = tau_xs(3,1)*2;
        sigmas(3,3) = sqrt(sigmas(3,1)^2 + 3*tau_xs(3,1)^2);
        sigmaSF = SF * max(sigmas(3,:));

        accuracy = abs(sigmaSF - sigmaYield)/sigmaYield;
        Tubet = sigmaSF/sigmaYield * Tubet;
      end

      tMins(3,:) = SF*sigmas(3,:)/sigmaYield * Tubet;
      Weight(3,j) = rho * pi*(Ro^2-Ri^2) * TubeL(3); % [kg]

      % -- trunnion beam --

      Ro = Radii(h,4);
      L = TubeL(4);
      l1 = L / 2;
      xp = 0:0.05:L;

      % in xz-plane

      Ra(3) = -Rb(3)/L^2*3*(L-l1)^2 - Mby/L^2*6*(L-l1) + Rb(3)/L^3*2*(L-l1)^3 + Mby/L^3*6*(L-l1)^2;
      May = Ra(3)/2*L + Rb(3)/(2*L)*(L-l1)^2 + Mby*(L-l1)/L;

      x1 = xp(xp<=l1); % 0<x<l1
      wpp1 = -May + Ra(3)*x1; % moment about y-axis
      x2 = xp(xp>=l1); % l1<x<L
      wpp2 = -May + Ra(3)*x2 + Rb(3)*(x2-l1) + Mby;

      % similar in xy-plane

      Ra(2) = -Rb(2)/L^2*3*(L-l1)^2 + Mbz/L^2*6*(L-l1) + Rb(2)/L^3*2*(L-l1)^3 - Mbz/L^3*6*(L-l1)^2;
      Maz = -Ra(2)/2*L - Rb(2)/(2*L)*(L-l1)^2 - Mbz*(L-l1)/L;

      vpp1 = Maz + Ra(2)*x1; % moment about z-axis
      vpp2 = Maz + Ra(2)*x2 + Rb(2)*(x2-l1) - Mbz;

      % maximum normal stress due to bending and axial force
      My = wpp2(1); % at B
      Mz = vpp2(1);
      N = Rb(1);

      % shear stress due to torsion and shear forces
      T = Mbx; % [Nm]
      Sy = Rb(2);
      Sz = Rb(3);

      accuracy = 1;
      t = 0.001;
      TrunionIncreases = 0;
      while accuracy > MaxStressToStressError
        if t > Ro*0.9
          TrunionIncreases = TrunionIncreases + 1;
          Ro = Ro * 1.1;
        end
        Ri = Ro-t;

        sigmas(4,1) = N/(pi*(Ro^2-Ri^2)) + Ro*sqrt(My^2+Mz^2) / (pi/4*(Ro^4-Ri^4));
        tau_xs(4,1) = 2/(pi*(Ro^4-Ri^4)) * ( T*Ro + (4*(Ro^3-Ri^3)*sqrt(Sy^2+Sz^2)) / (3*t) );

        % axial yield, max shear stress theory or Mises yield criterion
        sigmas(4,2) = tau_xs(4,1)*2;
        sigmas(4,3) = sqrt(sigmas(4,1)^2 + 3*tau_xs(4,1)^2);
        sigmaSF = SF * max(sigmas(4,:));

        accuracy = abs(sigmaSF - sigmaYield)/sigmaYield;
        t = sigmaSF/sigmaYield * t;
      end
      if TrunionIncreases ~= 0 && ~exist('ShowedMsg','var')
        obj.showMessage(['trunnion radius increased ' num2str(TrunionIncreases) 'x']);
        ShowedMsg = true;
      end

      tMins(4,:) = SF*sigmas(4,:)/sigmaYield * t;
      Weight(4,j) = rho * pi*(Ro^2-Ri^2) * TubeL(4); % [kg]


      sigma(:,j) = max(sigmas,[],2);
      tau(:,j) = max(tau_xs,[],2);
      tMin(:,j) = max(tMins,[],2);


      if plotresults && i == 1 && h ==2 && j == 1 % select load case no. j

        % --- internal forces, moments, stresses and displacements ---

        % -- Axle --
        L = TubeL(1)/2;
        R = Radii(h,1); % outer radius tube
        t = max(tMins(1,:)); % tube wall thickness
        Izz = pi/4 *((R+t/2)^4 - (R-t/2)^4); % [m^4]
        Ixx = Izz;

        % - in yz-plane -
        wpp1ih = -Cx(2,1) + F(2,3)*y1ih;
        wp1ih = -Cx(2,1)*y1ih + F(2,3)/2*y1ih.^2 + Cx(2,1)*L - F(2,3)/2*L^2;
        w1ih = 1/(E*Ixx) * ( -Cx(2,1)/2*y1ih.^2 + F(2,3)/6*y1ih.^3 + (Cx(2,1)*L - F(2,3)/2*L^2)*y1ih ...
          - Cx(2,1)/2*L^2 + F(2,3)/3*L^3 );

        wpp2ih = -Cx(2,1) + F(2,3)*y2ih + Mgx - Rg(3)*(y2ih-L);
        wp2ih = -Cx(2,1)*y2ih + F(2,3)/2*y2ih.^2 + Mgx*(y2ih-L) - Rg(3)/2*(y2ih-L).^2 + Cx(2,1)*L - F(2,3)/2*L^2;
        w2ih = 1/(E*Ixx) * ( -Cx(2,1)/2*y2ih.^2 + F(2,3)/6*y2ih.^3 + Mgx/2*(y2ih-L).^2 - Rg(3)/6*(y2ih-L).^3 ...
          + (Cx(2,1)*L - F(2,3)/2*L^2)*y2ih - Cx(2,1)/2*L^2 + F(2,3)/3*L^3 );

        % - in xy-plane -

        upp1hi = F(2,1)*y1ih;
        up1hi = F(2,1)/2*y1ih.^2 + -F(2,1)/2*L^2;
        u1hi = 1/(E*Izz) * ( F(2,1)/6*y1ih.^3 - F(2,1)/2*L^2*y1ih + F(2,1)/3*L^3 );

        upp2hi = F(2,1)*y2ih - Mgz - Rg(1)*(y2ih-L);
        up2hi = F(2,1)/2*y2ih.^2 + - Mgz*(y2ih-L) - Rg(1)/2*(y2ih-L).^2 + -F(2,1)/2*L^2;
        u2hi = 1/(E*Izz) * ( F(2,1)/6*y2ih.^3 - Mgz/2*(y2ih-L).^2 - Rg(1)/6*(y2ih-L).^3 - F(2,1)/2*L^2*y2ih + F(2,1)/3*L^3 );



        % -- truck beam --

        L = TubeL(2);
        W = L/2;
        R = Radii(h,2);
        t = max(tMins(2,:)); % tube wall thickness
        Izz = pi/4 *((R+t/2)^4 - (R-t/2)^4); % [m^4]
        Iyy = Izz;

        % - in xz plane -
        xp = 0:0.01:L; % x' in axial direction
        x1gj = xp(xp<=W);
        x2gj = xp(xp>=W);

        wpp1gj = Rg(3)*x1gj;
        wp1gj = Rg(3)/2*x1gj.^2 + -Rg(3)/2*W^2;
        w1gj = 1/(E*Iyy) * ( Rg(3)/6*x1gj.^3 - Rg(3)/2*W^2*x1gj + Rg(3)/3*W^3 );

        wpp2gj = Rg(3)*x2gj - Rf(3)*(x2gj-W) + Mfy;
        wp2gj = Rg(3)/2*x2gj.^2 - Rf(3)/2*(x2gj-W).^2 + Mfy*(x2gj-W) + -Rg(3)/2*W^2;
        w2gj = 1/(E*Iyy) * ( Rg(3)/6*x2gj.^3 - Rf(3)/6*(x2gj-W).^3 + Mfy/2*(x2gj-W).^2 + ...
          -Rg(3)/2*W^2*x2gj + Rg(3)/3*W^3 );

        % - in xy-plane -
        vpp1gj = Mgz + Rg(2)*x1gj;
        vp1gj = Mgz*x1gj + Rg(2)/2*x1gj.^2 - Mgz*W - Rg(2)/2*W^2;
        v1gj = 1/(E*Izz) * ( Mgz/2*x1gj.^2 + Rg(2)/6*x1gj.^3 - (Mgz*W + Rg(2)/2*W^2)*x1gj ...
          + Rg(2)/3*W^3 + Mgz/2*W^2 );

        vpp2gj = Mgz + Rg(2)*x2gj - Rf(2)*(x2gj-W) - Mfz;
        vp2gj = Mgz*x2gj + Rg(2)/2*x2gj.^2 - Rf(2)/2*(x2gj-W).^2 - Mfz*(x2gj-W) - Mgz*W - Rg(2)/2*W^2;
        v2gj = 1/(E*Izz) * ( Mgz/2*x2gj.^2 + Rg(2)/6*x2gj.^3 - Rf(2)/6*(x2gj-W).^3 - ...
          Mfz/2*(x2gj-W).^2 - (Mgz*W + Rg(2)/2*W^2)*x2gj + Rg(2)/3*W^3 + Mgz/2*W^2 );



        % -- piston cylinder --

        t = max(tMins(3,:)); % tube wall thickness
        Ri = Radii(h,3);
        Ixx = pi/4 *((Ri+t)^4 - Ri^4);
        Iyy = Ixx;

        % - in xz-plane -
        upp1bf = -Mby - Rb(1)*z1bf;
        up1bf = -Mby*z1bf - Rb(1)/2*z1bf.^2;
        u1bf = 1/(E*Iyy) * ( -Mby/2*z1bf.^2 - Rb(1)/6*z1bf.^3 );

        upp2bf = -Mby - Rb(1)*z2bf - (Fdx+Fsx)*(z2bf-zs(h));
        up2bf = -Mby*z2bf - Rb(1)/2*z2bf.^2 - (Fdx+Fsx)/2*(z2bf-zs(h)).^2;
        u2bf = 1/(E*Iyy) * ( -Mby/2*z2bf.^2 - Rb(1)/6*z2bf.^3 - (Fdx+Fsx)/6*(z2bf-zs(h)).^3);

        % - in yz-plane -
        vpp1bf = -Mbx - Rb(2)*z1bf;
        vp1bf = -Mbx*z1bf - Rb(2)/2*z1bf.^2 + (Rb(2)/6*zs(h)^2 + ydmax*(E*Iyy)/zs(h));
        v1bf = 1/(E*Ixx) * ( -Mbx/2*z1bf.^2 - Rb(2)/6*z1bf.^3 + (Rb(2)/6*zs(h)^2 + ydmax*(E*Iyy)/zs(h))*z1bf);

        vpp2bf = -Mbx - Rb(2)*z2bf - (Fdy+Fsy)*(z2bf-zs(h));
        vp2bf = -Mbx*z2bf- Rb(2)/2*z2bf.^2 - (Fdy+Fsy)/2*(z2bf-zs(h)).^2 + (Rb(2)/6*zs(h)^2 + ydmax*(E*Iyy)/zs(h));
        v2bf = 1/(E*Ixx) * ( -Mbx/2*z2bf.^2 - Rb(2)/6*z2bf.^3 - (Fdy+Fsy)/6*(z2bf-zs(h)).^3 + (Rb(2)/6*zs(h)^2 + ydmax*(E*Iyy)/zs(h))*z2bf );



        % -- Trunnion --
        % in xz-plane

        L = TubeL(4);
        l1 = L / 2;
        R = Radii(h,4);
        t = max(tMins(4,:)); % tube wall thickness
        Izz = pi/4 *((R+t/2)^4 - (R-t/2)^4); % [m^4]
        Iyy = Izz;

        % w = May/2*<x>^2 + Ra(3)/6*<x>^3 + Fz/6*<x-l1>^3 - Cy/2*<x-l1>^2

        xp = 0:0.05:L;

        x1ac = xp(xp<=l1); % 0<x<l1
        % wppp1 = Ra(3);
        wpp1ac = -May + Ra(3)*x1ac; % moment about y-axis
        wp1ac = -May*x1ac.^1 + Ra(3)/2*x1ac.^2; % rotation
        w1ac = 1/(E*Iyy) * (-May/2*x1ac.^2 + Ra(3)/6*x1ac.^3); % displacement

        x2ac = xp(xp>=l1); % l1<x<L
        % wppp2 = Ra(3) + Rb(3);
        wpp2ac = -May + Ra(3)*x2ac + Rb(3)*(x2ac-l1) + Mby;
        wp2ac = -May*x2ac.^1 + Ra(3)/2*x2ac.^2 + Rb(3)/2*(x2ac-l1).^2 + Mby*(x2ac-l1);
        w2ac = 1/(E*Iyy) * (-May/2*x2ac.^2 + Ra(3)/6*x2ac.^3 + Rb(3)/6*(x2ac-l1).^3 + Mby/2*(x2ac-l1).^2);


        % similar in xy-plane

        % vppp1 = Ra(2);
        vpp1ac = Maz + Ra(2)*x1ac; % moment about z-axis
        vp1ac = Maz*x1ac.^1 + Ra(2)/2*x1ac.^2; % rotation
        v1ac = 1/(E*Izz) * (Maz/2*x1ac.^2 + Ra(2)/6*x1ac.^3); % displacement

        % vppp2 = Ra(2) + Rb(2);
        vpp2ac = Maz + Ra(2)*x2ac + Rb(2)*(x2ac-l1) - Mbz;
        vp2ac = Maz*x2ac.^1 + Ra(2)/2*x2ac.^2 + Rb(2)/2*(x2ac-l1).^2 - Mbz*(x2ac-l1);
        v2ac = 1/(E*Izz) * (Maz/2*x2ac.^2 + Ra(2)/6*x2ac.^3 + Rb(2)/6*(x2ac-l1).^3 - Mbz/2*(x2ac-l1).^2);



        obj.Controller.getFigure(126); % displacement plot
        hold on
        hLegend = [];
        LegendStr = {};
        % axle
        if (any(w1ih) || any(w2ih))
          hLegend(end+1) = plot([y1ih y2ih],[w1ih w2ih],'Color',[0 0 0]);
          LegendStr(end+1) = {'axle w'};
        end
        if (any(u1hi) || any(u2hi))
          hLegend(end+1) = plot([y1ih y2ih],[u1hi u2hi],'Color',[1 0 0]);
          LegendStr(end+1) = {'axle u'};
        end
        % truck
        if (any(w1gj) || any(w2gj))
          hLegend(end+1) = plot([x1gj x2gj],[w1gj w2gj],'Color',[0 0.9 1]);
          LegendStr(end+1) = {'truck w'};
        end
        if (any(v1gj) || any(v2gj))
          hLegend(end+1) = plot([x1gj x2gj],[v1gj v2gj],'Color',[0 1 0]);
          LegendStr(end+1) = {'truck v'};
        end
        % piston cylinder
        if (any(w1gj) || any(w2gj))
          hLegend(end+1) = plot([z1bf z2bf],[u1bf u2bf],'Color',[0.5 0.5 1]);
          LegendStr(end+1) = {'piston cylinder u'};
        end
        if (any(v1gj) || any(v2gj))
          hLegend(end+1) = plot([z1bf z2bf],[v1bf v2bf],'Color',[0.9 1 0]);
          LegendStr(end+1) = {'piston cylinder v'};
        end
        % trunnion
        if (any(w1ac) || any(w2ac))
          hLegend(end+1) = plot([x1ac x2ac],[w1ac w2ac],'Color',[0.9 0 1]);
          LegendStr(end+1) = {'trunnion w'};
        end
        if (any(v1ac) || any(v2ac))
          hLegend(end+1) = plot([x1ac x2ac],[v1ac v2ac],'Color',[0 1 0.9]);
          LegendStr(end+1) = {'trunnion v'};
        end
        legend(hLegend,'String',LegendStr,'Location','NorthEastOutside');
        hold off

        obj.Controller.getFigure(127); % moment plot
        hold on
        hLegend = [];
        LegendStr = {};
        % axle
        if (any(wpp1ih) || any(wpp2ih))
          hLegend(end+1) = plot([y1ih y2ih],[wpp1ih wpp2ih],'Color',[0 0 0]);
          LegendStr(end+1) = {'axle Mx'};
        end
        if (any(upp1hi) || any(upp2hi))
          hLegend(end+1) = plot([y1ih y2ih],[upp1hi upp2hi],'Color',[1 0 0]);
          LegendStr(end+1) = {'axle Mz'};
        end
        % truck
        if (any(wpp1gj) || any(wpp2gj))
          hLegend(end+1) = plot([x1gj x2gj],[wpp1gj wpp2gj],'Color',[0 0.9 1]);
          LegendStr(end+1) = {'truck My'};
        end
        if (any(vpp1) || any(vpp2))
          hLegend(end+1) = plot([x1gj x2gj],[vpp1gj vpp2gj],'Color',[0 1 0]);
          LegendStr(end+1) = {'truck Mz'};
        end
        % piston cylinder
        if (any(w1gj) || any(w2gj))
          hLegend(end+1) = plot([z1bf z2bf],[upp1bf upp2bf],'Color',[0.5 0.5 1]);
          LegendStr(end+1) = {'piston cylinder My'};
        end
        if (any(v1gj) || any(v2gj))
          hLegend(end+1) = plot([z1bf z2bf],[vpp1bf vpp2bf],'Color',[0.9 1 0]);
          LegendStr(end+1) = {'piston cylinder Mx'};
        end

        % trunnion
        if (any(wpp1ac) || any(wpp2ac))
          hLegend(end+1) = plot([x1ac x2ac],[wpp1ac wpp2ac],'Color',[0.9 0 1]);
          LegendStr(end+1) = {'trunnion My'};
        end
        if (any(vpp1ac) || any(vpp2ac))
          hLegend(end+1) = plot([x1ac x2ac],[vpp1ac vpp2ac],'Color',[0 1 0.9]);
          LegendStr(end+1) = {'trunnion Mz'};
        end
        legend(hLegend,'String',LegendStr,'Location','NorthEastOutside');
        hold off

      end

    end
    Weight(1,:) = Weight(1,:) * NAxles;
    Thicknesses(:,i,h) = max(tMin,[],2);
    TotalWeights(:,i,h) = max(Weight,[],2);
  end
  
  if GabrielConcept
    TotalWeights(1:2,:,h) = 0; % no axle and truck weight
  end
  
  TotalStrucWeight(h,:) = sum(TotalWeights(:,:,h));
end

if NBogieTypes(1,:) == 1
  % for all solutions same nose bogie
  TotalStrucWeight(1,:) = TotalStrucWeight(1,1);
end

% Add fittings, controls and miscellaneous to structural weight
% source: Currey p. 264
TotalStrucWeightWMisc(1,:) = TotalStrucWeight(1,:) * 1.44;
TotalStrucWeightWMisc(2,:) = TotalStrucWeight(2,:) * 1.23;
if Nstruts > 2, TotalStrucWeightWMisc(3,:) = TotalStrucWeight(3,:) * 1.23; end

TotalWeightPerBogie = TotalStrucWeightWMisc + BogieNWheels .* (TyreWeight + RimWeight + BrakeWeight);

% convert outer radii of truck and trunnion to inner
Radii = reshape(Radii',[],1,NGearGroups);
Radii = repmat(Radii,1,NBogieTypes(2));
Radii(1:4,2:NBogieTypes(2)) = 0;
Radii(2,:,:) = Radii(2,:,:) - Thicknesses(2,:,:);
Radii(4,:,:) = Radii(4,:,:) - Thicknesses(4,:,:);

if GabrielConcept
  Radii(1:2,:,:) = 0;
  Thicknesses(1:2,:,:) = 0;
  TotalWeightPerBogie = TotalStrucWeightWMisc;
end

obj.Results.TotalStrucWeight = TotalStrucWeight;
obj.Results.TotalWeight = TotalWeightPerBogie;
obj.Results.NoseGear.Mass = TotalWeightPerBogie(1,MinNWheelsSolution)*NStrutsPerGroup(1);
obj.Results.NoseGear.CGz = obj.Results.NoseGear.Length / 3;
obj.Results.NoseGear.InnerR = cellstr(num2str(Radii(:,:,1)','%10.4e;'));
obj.Results.NoseGear.Thicknesses = cellstr(num2str(Thicknesses(:,:,1)','%10.4e;'));
obj.Results.NoseGear.TotalWeights = cellstr(num2str(TotalWeights(:,:,1)','%10.4e;'));
obj.Results.MainGear.WingBogieMass = TotalWeightPerBogie(2,MinNWheelsSolution)*NStrutsPerGroup(2);
obj.Results.MainGear.WingBogieCGz = obj.Results.MainGear.WingBogieLength / 3;
obj.Results.MainGear.WingBogieInnerR = cellstr(num2str(Radii(:,:,2)','%10.4e;'));
obj.Results.MainGear.WingBogieThicknesses = cellstr(num2str(Thicknesses(:,:,2)','%10.4e;'));
obj.Results.MainGear.WingBogieTotalWeights = cellstr(num2str(TotalWeights(:,:,2)','%10.4e;'));
if Nstruts > 2
  obj.Results.MainGear.FuseBogieMass = TotalWeightPerBogie(3,MinNWheelsSolution)*NStrutsPerGroup(3);
  obj.Results.MainGear.FuseBogieCGz = obj.Results.MainGear.FuseBogieLength / 3;
  obj.Results.MainGear.FuseBogieInnerR = cellstr(num2str(Radii(:,:,3)','%10.4e;'));
  obj.Results.MainGear.FuseBogieThicknesses = cellstr(num2str(Thicknesses(:,:,3)','%10.4e;'));
  obj.Results.MainGear.FuseBogieTotalWeights = cellstr(num2str(TotalWeights(:,:,3)','%10.4e;'));
end
TotalWeight = sum(TotalWeightPerBogie.*repmat(NStrutsPerGroup,1,NBogieTypes(2)));
obj.Results.TotalWeight = TotalWeight;
obj.Results.Mass = TotalWeight(MinNWheelsSolution);
end
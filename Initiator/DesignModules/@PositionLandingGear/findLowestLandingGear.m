function findLowestLandingGear(obj,WR)

% === get landing gear xml input ===
displayWarnings = obj.displayWarnings;

TotalNStruts = obj.ModuleInput.NumStruts;  % main gear
MainGearStowage = obj.ModuleInput.MainGearStowage;
MainGearStowageWidth = obj.ModuleInput.MainGearStowageWidth;
fuseFairingHeight = obj.ModuleInput.FuselageFairingHeight;
NoseGearStowage = obj.ModuleInput.NoseGearStowage;

MinNoseGearLoad = obj.ModuleInput.MinNoseGearLoad;
MaxNoseGearLoad = obj.ModuleInput.MaxNoseGearLoad;

fusePart = obj.Aircraft.findPart('Fuselage');
mainWingPart = obj.Aircraft.findPart('MainWing');
equivalentWing = mainWingPart.equivalentWing;
enginePart = obj.Aircraft.findPart('Engine');
verticaltailPart = obj.Aircraft.findPart('VerticalTail');
if length(verticaltailPart) > 1
    verticaltailPart = verticaltailPart{1};
end
CWE2MainGearPart = obj.Aircraft.Parts.MainGear1;
CWE2TyreDiameter = CWE2MainGearPart(1).TyreDiameter;
CWE2TyreThickness = CWE2MainGearPart(1).TyreThickness;

zRef = obj.zRef;

% === get variables from aircraft ===
wingAR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
wingQuarterChordSweep = equivalentWing.Sweep(0.25);
wingTipTE = mainWingPart.getPosOnTrailingEdge(1);
wingGearTE = mainWingPart.getPosOnTrailingEdge(CWE2MainGearPart.Position(2)/wingTipTE(2));
refArea = obj.Aircraft.Reference.Area;

fuseWidth = fusePart.Diameter;
fuseLength = fusePart.Length; % [m]
fuseFloorZPosition = 0; % pax floor
xfuseBottomCurve = fusePart.CenterAirfoil(:,1);
zfuseBottomCurve = fusePart.CenterAirfoil(:,3);


%% -- Rear and auxiliary spar properties --

wingNSpars = size(mainWingPart.Spars,2);

[wingFwdSparX, wingFwdSparY, wingFwdSparZ] = mainWingPart.Spars(1).getGeometry;
NFwdSparPts = size(wingFwdSparX,1) / 2;

[wingRearSparX, wingRearSparY, wingRearSparZ] = mainWingPart.Spars(2).getGeometry;
NRearSparPts = size(wingRearSparX,1) / 2;

if wingNSpars == 3
  % has auxiliary spar
  [wingAuxSparX, wingAuxSparY, wingAuxSparZ] = mainWingPart.Spars(3).getGeometry;
  NAuxSparPts = size(wingAuxSparX,1) / 2;
  AuxSparWingFusePtX = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1:NAuxSparPts), fuseWidth/2);
end

% Spar x location estimate, based on CWE2 lateral gear position
RearSparEstX = interp1(wingRearSparY(1:NRearSparPts), wingRearSparX(1 : NRearSparPts), CWE2MainGearPart.Position(2));

if wingNSpars == 3 && CWE2MainGearPart.Position(2) < wingAuxSparY(1)
%   AuxSparEstX = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1 : NAuxSparPts), CWE2MainGearPart.Position(2));
  AuxSparEstX = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1 : NAuxSparPts), fuseWidth/2);
  MainGearEstLonPosition = AuxSparEstX - 0.1 * (AuxSparEstX - RearSparEstX);
  % x position needs to be aft of rear spar, assuming the wing doesn't sweep fwd
  xMainGear_min_BtwnSpars = interp1(wingRearSparY(1:NRearSparPts), wingRearSparX(1 : NRearSparPts), CWE2MainGearPart.Position(2));
else
  MainGearEstLonPosition = RearSparEstX;
  xMainGear_min_BtwnSpars = interp1(wingFwdSparY(1:NFwdSparPts), wingFwdSparX(1 : NFwdSparPts), CWE2MainGearPart.Position(2));
end


%% -- Get on-the-wing engine properties

% 2 engines on wings
% 2 engines on wings + 1 on vertical tail
% 2 engines aft fuselage
% 4 engines on wings
% 6 engines on wings [1 2 3 4 5 6], [5 3 1 2 4 6], [6 5 4 1 2 3]
enginepositions_right = zeros(1,3);
engineRadius = zeros(1,1);
engineLength = zeros(1,1);
WingEngine = zeros(1,1);
j = 0;
for i = 1:length(enginePart)
    if strcmpi(enginePart{i}.Location, 'Main Wing') && enginePart{i}.Position(2) > 0
        j = j + 1;
        % only right wing engines (assuming symmetry)
        enginepositions_right(j,:) = enginePart{i}.Position;
        engineRadius(j,1) = enginePart{i}.Diameter / 2;
        engineLength(j) = enginePart{i}.Length;
        WingEngine(i) = true;
    else
        WingEngine(i) = false;
    end
end
noRightWingEngines = j;

if any(WingEngine)
    AllFuseEngines = false;
else
    AllFuseEngines = true; 
end




%% -- Performance properties

ATM = Atmosphere(0);
ATMcruise = Atmosphere(obj.Aircraft.Requirements.Altitude);
CLmax_TO = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
CLmax_L = obj.Aircraft.PerformanceParameters.CLmaxLanding;
CLmax_Clean = obj.Aircraft.PerformanceParameters.CLmaxClean;
CruiseWeight = sqrt(WR.HarmonicMission.MTOM*WR.HarmonicMission.MLM)*ATMcruise.Gravity;
CL_Cruise = CruiseWeight / (0.5*ATMcruise.Density*(ATMcruise.SpeedOfSound*obj.Aircraft.Requirements.CruiseMach)^2*refArea);

Vlof = sqrt(WR.HarmonicMission.MTOM*ATM.Gravity / (0.5*ATM.Density*CLmax_TO*refArea));
Vapp = sqrt(WR.HarmonicMission.MLM*ATM.Gravity / (0.5*ATM.Density*CLmax_L*refArea));
CLalpha = (2 * pi * cosd(wingQuarterChordSweep)) / (1 + 2 / wingAR); % [1/rad] XXX

xCGaft = WR.CGground(2,1);
xCGfwd = WR.CGground(1,1);
CGaft = (xCGaft - equivalentWing.MACLEPosition(1)) / equivalentWing.MAC;
CGfwd = (xCGfwd - equivalentWing.MACLEPosition(1)) / equivalentWing.MAC;
zCGaft = WR.CGground(2,3);



xMainGearStowageFwd = MainGearStowage(1) * fuseLength;
xMainGearStowageAft = MainGearStowage(2) * fuseLength;
zMainGearStowageTop = fuseFloorZPosition;
zMainGearStowageBottom = zRef - fuseFairingHeight;
MainGearStowageWidth = MainGearStowageWidth * fuseWidth;
xNoseGearStowageFwd = NoseGearStowage(1) * fuseLength;
xNoseGearStowageAft = NoseGearStowage(2) * fuseLength;


xMainGearRange = [0 fuseLength];

xNoseGearMin = xMainGearRange - (xMainGearRange - xCGaft) / MinNoseGearLoad;
xNoseGearMax = xMainGearRange - (xMainGearRange - xCGfwd) / MaxNoseGearLoad;

[xMainGear_min_NoseLoad,xNoseGearMax] = polyxpoly(xMainGearRange,xNoseGearMin,xMainGearRange,xNoseGearMax);

% check if nose gear can be positioned in prescribed stowage space
xNoseGear_min_MainGearOnSpar = interp1(xMainGearRange,xNoseGearMin, MainGearEstLonPosition);
xMainGear_min_NoseStwg = (xNoseGearStowageAft - xCGaft / MinNoseGearLoad) * MinNoseGearLoad / (MinNoseGearLoad - 1);

if xNoseGear_min_MainGearOnSpar > xNoseGearStowageAft && TotalNStruts == 2
  obj.showMessage('Nose gear can only be placed outside prescribed stowage');
  xMainGear_min_NoseStwg = 0;
end


if TotalNStruts == 2 && xMainGear_min_NoseLoad > wingAuxSparX(1) && displayWarnings
  obj.showMessage(...
  ['Main gear cannot be positioned forward of auxiliary spar.\n' ...
  'Change the aft, fwd cg or aux spar position.']);
end

% Range of heights from engine (or fuselage) touching the ground to +4m
[zLowestEngine, LowestEngine_index] = min(enginepositions_right(:,3));
if ~AllFuseEngines
  h_g_min = zRef - zLowestEngine + engineRadius(LowestEngine_index);
else
  h_g_min = 0;
end
h_g_max = h_g_min + 4;
h_gs = h_g_min: 0.03: h_g_max;

% Range of pitch angles 
thetas = 5:15;
Nthetas = length(thetas);


%% -- Determine the position of the tailbumper on the fuselage for each theta
xTailbumper = zeros(Nthetas,1);
zTailbumper = zeros(Nthetas,1);

fuseAft = fuseLength*(1-fusePart.TailShapeFactor);
fuseAftIndex = find( xfuseBottomCurve > fuseAft, 1, 'first' );

py = polyfit(xfuseBottomCurve(fuseAftIndex:end), ...
  zfuseBottomCurve(fuseAftIndex:end),3);
pp = repmat(polyder(py), Nthetas, 1);
fuseAftScrape = polyval(pp(1,3),fuseLength);

for i = 1:Nthetas
  if tand(thetas(i)) >= fuseAftScrape
    % the scrape angle of the aft fuselage does not reach theta
    xTailbumper(i) = fuseLength;
    zTailbumper(i) = zfuseBottomCurve(end);
  else
    pp(i,3) = pp(i,3) - tand(thetas(i));
    r = roots(pp(i,:));
    xTailbumper(i) = r(r > fuseAft);
    zTailbumper(i) = polyval(py,xTailbumper(i));
  end
end



% source Torenbeek p. 351
p = 0.20; % range 0.15-0.20

% highest angle of attack at normal operational use [deg]
alpha_lof = rad2deg( (1 + 2/wingAR)*(CLmax_Clean-CL_Cruise-p*CLmax_TO)/cosd(wingQuarterChordSweep) ...
                        - 1/wingAR )/(2*pi); % [deg]

rows = length(h_gs);
cols = Nthetas;
initmat = zeros(rows, cols);
initvec = zeros(rows, 1);
infeasible = initmat;
hAC = initvec;
hCG = initvec;
if ~AllFuseEngines, hNacelle = zeros(rows, 1, noRightWingEngines); end
hTailbumper = initmat;
ADG = initvec;
zMLG = initvec;
xMainGear_min_pitch = initmat;
l_1 = initmat;
l_2 = initmat;
thetaLOF = initmat;
thetaTD = initmat;
l_m_min_td = initmat;
xMainGear_min_td = initmat;
l_m = initmat;
xNoseGear_min = initmat;
xNoseGear_max = initmat;
xNoseGear = initmat;
xNoseGearFwdLimit = initvec;
l_n = initmat;
l_l = initmat;
l_n_min = initmat;
MainGearwheelbase = initmat;
xWingMainGear = initmat;
xMainGear = initmat;
yMainGear_min_tipclearance = initmat;
yMainGear_min_engineclearance = initmat;
yMainGear_min_turnover = initmat;
yMainGear_min_stability = initmat;
yMainGear_min_gearscollide = initmat;
yMainGear = initmat;
MainGearLength = initmat;
MainGearTrack = initmat;


for i = 1:rows
  
  % ground is at zRef - h_g, where zRef is negative
  hAC(i,1) = -(zRef - h_gs(i) - verticaltailPart.Position(3)) + verticaltailPart.Span;
  hCG(i,1) = -(zRef - h_gs(i) - zCGaft); % maximum height of the cg wrt ground [m], temp
  hTailbumper(i,:) = -zRef + h_gs(i) + zTailbumper;

  %   -- ADG Aircraft Design Group --
  % categorises the aircraft according to its height or span
  % s aircraft span [m], h aircraft height [m]
  % 
  % source: FAA Advisory Circular No. 150/5300-13A, http://www.faa.gov/airports/resources/
  %  advisory_circulars/index.cfm/go/document.current/documentNumber/150_5300-13/
  s = mainWingPart.Span;
  h = hAC(i);
  
  if h < 6
    ADG1 = 1;
  elseif h >= 6 && h < 9
    ADG1 = 2;
  elseif h >= 9 && h < 13.5
    ADG1 = 3;
  elseif h >= 13.5 && h < 18.5
    ADG1 = 4;
  elseif h >= 18.5 && h < 20
    ADG1 = 5;
  elseif h >= 20 && h < 24.5
    ADG1 = 6;
  elseif h >= 24.5
    ADG1 = 6; % fallback for larger concept ac
  end

  if s < 15
    ADG2 = 1;
  elseif s >= 15 && s < 24
    ADG2 = 2;
  elseif s >= 24 && s < 36
    ADG2 = 3;
  elseif s >= 36 && s < 52
    ADG2 = 4;
  elseif s >= 52 && s < 65
    ADG2 = 5;
  elseif s >= 65 && s < 80
    ADG2 = 6;
  elseif s >= 80
    ADG2 = 6; % fallback for larger concept ac
  end

  if ADG1 > ADG2
    ADG(i,1) = ADG2;
  else
    ADG(i,1) = ADG1;
  end
  
  %   -- end ADG Aircraft Design Group --
  
  
  zMLG(i,1) = zRef - h_gs(i); % vertical main gear position on the ground
  
  if ADG(i) > 2
    % large aircraft type
    delta_theta_delta_t = 3; % rate of rotation [deg/s], 3-4 = typical for large transport ac
  else
    % small aircraft type
    delta_theta_delta_t = 4; % 4-5 typical
  end
  
  if ~AllFuseEngines
    for k = 1:noRightWingEngines
      hNacelle(i,1,k) =  h_gs(i) - zRef + enginepositions_right(k,3) - engineRadius(k);
      if hNacelle(i,1,k) < -0.1 && displayWarnings
        % nacelle goes through ground
        obj.showMessage(['Engine nacelle ' num2str(k) ' goes through the ground.']);
      end
    end
    obj.Results.NacelleHeight = hNacelle(i,1,1);
  end

  
  % pitch angle limit on aft position mlg
  
  xMainGear_min_pitch(i,:) = xTailbumper - abs(zRef - h_gs(i) - zTailbumper) ./ tand(thetas)';
  % 49x19R20 goodyear flightleader, total static deflection of shock strut and tyre upon landing [m], temp
  e_s = (49 / 2 - 20.3) * 2.54 / 100;
  l_1(i,:) = e_s ./ sind(thetas); % diagonal distance between tyre contact point (upon landing) and ground
  l_2(i,:) = abs(hTailbumper(i,:) ./ sind(thetas));  % diagonal distance between tail bumper and ground, temp
    
  % pitch angle required at lift off [deg]
  % lower value desireable for future stretching of the aircraft (15% longer tail section)
  thetaLOF(i,:) = alpha_lof + delta_theta_delta_t * (2 .* l_1(i,:) / Vlof ...
    + sqrt((l_2(i,:) .* CLmax_TO) / (Atmosphere(0).Gravity * CLalpha) )); % typically 12-15 deg
  
  % pitch angle required at touch down
  thetaTD(i,:) = thetaLOF(i,:); % assumption
  
  
  % touchdown limit (tyres and struts deflated)
  l_m_min_td(i,:) = (hCG(i) + e_s) * tand(thetaTD(i,:)); % minimum longitudinal distance between cg and main gears
  xMainGear_min_td(i,:) = l_m_min_td(i,:) + xCGaft;
  

  
  for j = 1:cols

    % set longitudinal main gear position
    xMainGear(i,j) = max([xMainGear_min_pitch(i,j) xMainGear_min_td(i,j) xMainGear_min_BtwnSpars xMainGear_min_NoseLoad xMainGear_min_NoseStwg]);
    % pitch angle at touchdown and lift off limit for 2 strut aircraft
    if TotalNStruts == 2
      if (thetaTD(i,j) > thetas(j)) || (thetaLOF(i,j) > thetas(j))
        infeasible(i,j) = 1;
      end
      xWingMainGear(i,j) = xMainGear(i,j);
    else
      % set longitudinal main gear position, 3 or 4 struts
      xWingMainGear(i,j) = max([xMainGear_min_td(i,j) xMainGear_min_BtwnSpars]);
    end
    
    
    % check if main gear can be stowed longitudinally
    if xWingMainGear(i,j) > (xMainGearStowageAft - CWE2TyreDiameter / 2)
      infeasible(i,j) = 7;
    end
    
    % 8% with the cg. aft and 15% with the cg forward, source: Currey p. 28
    %0.08=l_m / (l_m+l_n)
    %(l_m+l_n) =l_m/0.08
    %x_cgaft-x_nlg = l_m/0.08 -l_m
    %x_nlg_min(i,j) = x_CGaft - l_m(i,j) / 0.08 + l_m(i,j);
    xNoseGear_min(i,j) = xMainGear(i,j) - (xMainGear(i,j) - xCGaft) / MinNoseGearLoad;
    %0.15=(x_mlg-x_nlg - x_cgfwd + x_nlg)/(x_mlg-x_nlg)
    %x_mlg-x_nlg=(x_mlg-x_cgfwd)/0.15
    xNoseGear_max(i,j) = xMainGear(i,j) - (xMainGear(i,j) - xCGfwd) / MaxNoseGearLoad;
    
    % (<-h_g-> | <-range-> |
    
    l_m(i,j) = xMainGear(i,j) - xCGaft;
    
    % xmax < fwd; infeasible
    % xmax < xmin infeasible
    % xmax > aft; xmin > aft                         xnose = xmin
    
    % xmax > aft; xmin < aft; xmin > fwd             xmax = aft
    % xmax > aft; xmin < fwd                         xmax = aft; xmin = fwd
    % xmax < aft; xmax > fwd; xmin < aft; xmin > fwd -
    % xmax < aft; xmax > fwd; xmin < fwd             xmin = fwd
    
    xNoseGearFwdLimit(i) = xNoseGearStowageFwd + h_gs(i);
    
    if xNoseGear_max(i,j) < xNoseGearFwdLimit(i) % nose stowage limit
      infeasible(i,j) = 2;
      xNoseGear(i,j) = 0;
    elseif xNoseGear_max(i,j) < xNoseGear_min(i,j) % impossible
      infeasible(i,j) = 8;
      xNoseGear(i,j) = 0;
    elseif xNoseGear_max(i,j) > xNoseGearStowageAft && xNoseGear_min(i,j) > xNoseGearStowageAft
      % most fwd position possible
      xNoseGear(i,j) = xNoseGear_min(i,j);
    else
      if xNoseGear_max(i,j) > xNoseGearStowageAft
        xNoseGear_max(i,j) = xNoseGearStowageAft;
      end
      if xNoseGear_min(i,j) < xNoseGearFwdLimit(i)
        xNoseGear_min(i,j) = xNoseGearFwdLimit(i);
      end
      
      xNoseGear(i,j) = xNoseGear_min(i,j);% + (xNoseGear_max(i,j) - xNoseGear_min(i,j)) / 4;
    end
    
    % only feasible solutions
    if ~infeasible(i,j)
      % height of cg here at highest location and its aft most location
      l_n(i,j) = xCGaft - xNoseGear(i,j); % longitudinal distance between aft cg and nose gear, temp
      l_l(i,j) = xCGfwd - xNoseGear(i,j);
      MainGearwheelbase(i,j) = l_m(i,j) + l_n(i,j); % distance between nose and main gear
      
      
      % y position chosen of the mlg determines the height of the gear
      MaxRollAngle = 5;
      % wing tip clearance
      thetap = thetas(j);
      if TotalNStruts > 2
        thetap = thetaLOF(i,j); %  actual will be calculated later
      end
      % derived from Torenbeek eq 10.5 p. 350
      yMainGear_min_tipclearance(i,j) = ( tand(thetap)*abs(wingTipTE(1)-xWingMainGear(i,j)) ...
                                          - abs(wingTipTE(3)-wingGearTE(3)) ...
                                          - (h_gs(i)+e_s) ) / tand(MaxRollAngle) + wingTipTE(2);
      % Raymer p. 62


      % nacelles

      if AllFuseEngines
        yMainGear_min_engineclearance(i,j) = 0;
      else
        for k = 1:noRightWingEngines

          if ((enginepositions_right(k,1) + engineLength(k) / 2) - xWingMainGear(i,j)) < 0
            % engine in front of mlg
            yMLG_min_engineclearance_init = enginepositions_right(k,2) - (hNacelle(i,1,k) - 0.15) / tand(5);
            if yMLG_min_engineclearance_init > yMainGear_min_engineclearance(i,j)
              % find the maximum y position needed for clearing all engines
              yMainGear_min_engineclearance(i,j) = yMLG_min_engineclearance_init;
            end
          else
            % engine behind mlg, pitch will move the nacelle downwards
            % tand(5) = ( (h_nacelle - 0.15) - tand(theta) * ((x_engine + l_engine / 2) - x_mlg) ) / (y_engine - y_mlg)
            yMLG_min_engineclearance_init = -( (hNacelle(i,1,k) - 0.15) ...
              - tand(thetas(j)) * ((enginepositions_right(k,1) + engineLength(k) / 2) - xWingMainGear(i,j)) ) / tand(5) + enginepositions_right(k,2);
            if yMLG_min_engineclearance_init > yMainGear_min_engineclearance(i,j)
              yMainGear_min_engineclearance(i,j) = yMLG_min_engineclearance_init;
            end
          end
        end
      end

      % sideways turnover angle, determines limit min mlg track
      % neglecting nosewheel track
      %tand(63) = h_cg / ( ( l_n + track_nlg / ((track_mlg - track_nlg) / (l_m + l_n)) ) * sind(delta) )
      yMainGear_min_turnover(i,j) = tand(asind( hCG(i) / (l_n(i,j) * tand(63)) )) * (xWingMainGear(i,j) - xNoseGear(i,j));


      % stability limits during touchdown and taxiing
      % determines limit min mlg track

      % nlg position fixed, lower limit of the track mlg
      % sideways turnover limit, nlg fixed
      yMainGear_min_stability(i,j) = tand(asind(0.54 * hCG(i) / l_n(i,j))) * (l_n(i,j) + l_m(i,j));
      
      % fix the track of the mlg
      yMainGear(i,j) = max([yMainGear_min_tipclearance(i,j) yMainGear_min_engineclearance(i,j) yMainGear_min_turnover(i,j) yMainGear_min_stability(i,j) ]);
      
      % minimum outboard position required to prevent colliding of the 2 main landing gears when retracted
      MainGearLength(i,j) = abs(zRef - mainWingPart.Position(3)) + h_gs(i) + tand(mean(mainWingPart.Dihedrals)) * yMainGear(i,j);
      
      
      yMainGear_min_gearscollide(i,j) = MainGearLength(i,j) * 1.1; % assuming 10pct spacing between 2 gears
      
      if yMainGear(i,j) < yMainGear_min_gearscollide(i,j)
        yMainGear(i,j) = yMainGear_min_gearscollide(i,j);
      end

      if wingNSpars == 3 
        % position gear on x position of aux spar at wingroot
        SparX = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1 : NAuxSparPts), yMainGear(i,j));
        LastSparX = SparX;
        if TotalNStruts == 2 && xWingMainGear(i,j) > AuxSparWingFusePtX
          infeasible(i,j) = 6;
        end
      else
        % position gear on rear spar
        RearSparX = interp1(wingRearSparY(1:NRearSparPts), wingRearSparX(1 : NRearSparPts), yMainGear(i,j));
        LastSparX = RearSparX;
        if TotalNStruts == 2 && xWingMainGear(i,j) > RearSparX
          infeasible(i,j) = 6;
        end
      end

      
      % pitch angle at lift off limit for 3 or 4 strut aircraft
      if TotalNStruts == 3
        % assuming 2 forward wing bogies and 1 aft fuselage bogie and equal
        % N wheels on each bogie
        dxBogies = (xMainGear(i,j) - LastSparX) * 3;
        AftTheta = atand( -abs(zRef - h_gs(i) - zTailbumper(j)) / ...
          (xMainGear_min_pitch(i,j) + 2/3 * dxBogies - xTailbumper(j)) );
        
        if (thetaLOF(i,j) > AftTheta)
          infeasible(i,j) = 1;
        end
      elseif TotalNStruts == 4
        % assuming 2 forward wing bogies and 2 aft fuselage bogies and
        % equal N wheels on each bogie
        dxBogies = (xMainGear(i,j) - LastSparX) * 2;
        AftTheta = atand( -abs(zRef - h_gs(i) - zTailbumper(j)) / ... 
          (xMainGear_min_pitch(i,j) + 0.5 * dxBogies - xTailbumper(j)) );
        
        if (thetaLOF(i,j) > AftTheta)
          infeasible(i,j) = 1;
        end
      end
      
      
      % gear has to be positioned such that the main gear bogie can be stowed
      % in the fuselage belly;
      % gear needs to be inboard of the most inboard wing engine
      if yMainGear(i,j) > min(enginepositions_right(:,2)) && ~AllFuseEngines
        infeasible(i,j) = 3;
      end
      
      % upper limit on y position MLG to stow the bogie, (yMLG(i,j) - yWingRoot) * 1.2 > MLGLength(i,j)
      % assuming a minimum retraction angle of 40 deg
        MainGearMinRetractionAngle = 90 - acosd( (yMainGear(i,j) ...
          - MainGearStowageWidth/2) / sqrt((MainGearLength(i,j) - CWE2TyreDiameter)^2 + (CWE2TyreThickness*1.1)^2) ) + ...
          atand( (CWE2TyreThickness*1.1) / MainGearLength(i,j) );
        MainGearMinRetractionAngle = 90 - asind( (zRef-h_gs(i) + MainGearLength(i,j) ...
          - zMainGearStowageBottom) / sqrt(MainGearLength(i,j)^2 + (CWE2TyreThickness*1.2)^2) ) + ...
          atand( (CWE2TyreThickness*1.2) / MainGearLength(i,j) );
        MainGearMinRetractionAngle = atand( (zRef-h_gs(i) + MainGearLength(i,j) ...
          - zMainGearStowageBottom) / (yMainGear(i,j) - MainGearStowageWidth/2) ) - ...
          0*atand( (CWE2TyreThickness*1.2) / MainGearLength(i,j) );
      MainGearMinRetractionAngle = 10;
      if (yMainGear(i,j) - MainGearStowageWidth / 2) > (MainGearLength(i,j) - CWE2TyreDiameter) * cosd(MainGearMinRetractionAngle)
        infeasible(i,j) = 4;
      end
      
      MainGearTrack(i,j) = 2 * yMainGear(i,j);
      
      % mlg position fixed, most aft nlg position limit
      % sideways turnover limit, mlg fixed
      delta = atand( l_m(i,j) / (MainGearTrack(i,j) / 2) );
      l_n_min(i,j) = tand( asind( 0.54 * hCG(i) / (l_m(i,j) / sind(delta)) ) + delta ) * (MainGearTrack(i,j) /2) - l_m(i,j);
      if l_n(i,j) < l_n_min(i,j)
        infeasible(i,j) = 5;
      end
    end
  end
end


% % --- debug ---
% 
% alpha_lof
% thetaLOF_range = [min(min(thetaLOF)) max(max(thetaLOF))]
% CG_range = [CGfwd CGaft]
% xMLG_range = [min(min(xMLG)) max(max(xMLG))]
% 
% xNLG_min_range = [min(min(xNLG_min)) max(max(xNLG_min))]
% 
% xNLG_max_range = [min(min(xNLG_max)) max(max(xNLG_max))]
% 
% % --- end debug ---


% --- positioning feasibility plot ---
%
% points where the z axis is 0 represents a feasible solution
% different z values represent different limits:
%  1 = touchdown and takeoff pitch limit
%  2 = nosegear maximum load limit
%  3 = max y position main wing bogie stowage requirement
%  4 = min y position main wing bogie stowage requirement
%  5 = sideways turnover
%  6 = spar limits
%  7 = main gear lon stowage
%  8 = nosegear not feasible

% obj.Controller.getFigure(122);
% C = infeasible';
% mesh(h_gs,thetas,C)
figHandle = obj.Controller.getFigure(122);
hold on
[infeasiblex, infeasibley] = find(infeasible);
imagesc(thetas(infeasibley),h_gs(infeasiblex),infeasible,[0 8])
set(gcf,'PaperUnits','centimeters')
xSize = 16; ySize = 8;
% xLeft = (0-xSize)/2; yTop = (30-ySize)/2;
% set(gcf,'PaperPosition',[xLeft yTop xSize ySize])
gcfpos = get(gcf,'Position');
set(gcf,'Position',[gcfpos(1) gcfpos(2) xSize*50 ySize*50])
axis tight;
xlabel('Take-off scrape angle [deg]');
ylabel('Landing gear height [m]');
cs = bone(9);
colormap(cs(9:-1:1,:));
hcb = lcolorbar({'feasible','TD/TO','max nose load','max y stwg','lat pos',...
  'side turnover','spar limits','MLG lon stwg','nose infeasible'});
hcbpos = get(hcb,'Position');
hcbpos(1) = hcbpos(1)*0.96;
set(hcb,'Position',hcbpos)
hold off;

PlotTool.addPlot(figHandle,'Gear Feasibility',class(obj));
% --- end positioning feasibility plot ---

if obj.debug
  obj.Results.zRef = zRef;
  % positioning
  
  obj.Results.h_g_min = h_g_min;
  obj.Results.MainGear.xMainGear_min_NoseLoad = xMainGear_min_NoseLoad;
  obj.Results.MainGear.xMainGear_min_NoseStwg = xMainGear_min_NoseStwg;
  obj.Results.MainGear.yMainGear = yMainGear;
  obj.Results.MainGear.yMainGear_min_tipclearance = yMainGear_min_tipclearance;
  obj.Results.MainGear.yMainGear_min_engineclearance = yMainGear_min_engineclearance;
  obj.Results.MainGear.yMainGear_min_turnover = yMainGear_min_turnover;
  obj.Results.MainGear.yMainGear_min_stability = yMainGear_min_stability;
  obj.Results.wingRearSparX = wingRearSparX;
  obj.Results.wingRearSparY = wingRearSparY;
  obj.Results.wingNSpars = wingNSpars;
  if wingNSpars == 3
    obj.Results.wingAuxSparX = wingAuxSparX;
    obj.Results.wingAuxSparY = wingAuxSparY;
  end
  
  obj.Results.thetaLOFRange = thetaLOF;
  obj.Results.MainGear.xMLG_min_pitch = xMainGear_min_pitch;
  obj.Results.MainGear.xMLG_min_TDRange = xMainGear_min_td;
  obj.Results.MainGear.xMainGearRange = xWingMainGear;
  
  obj.Results.NoseGear.xNoseGearStowageFwd = xNoseGearStowageFwd;
  obj.Results.NoseGear.xNoseGearMinMainGearOnSpar = xNoseGear_min_MainGearOnSpar;
  obj.Results.NoseGear.xNoseGearStowageAft = xNoseGearStowageAft;
  obj.Results.NoseGear.xNoseGearFwdLimit = xNoseGearFwdLimit;
  obj.Results.NoseGear.xNoseGear_min = xNoseGear_min;
  obj.Results.NoseGear.xNoseGear_max = xNoseGear_max;
  
  obj.Results.h_gs = h_gs;
  obj.Results.alpha_lof = alpha_lof;
  obj.Results.thetas = thetas;
end

% find the lowest feasible gear height
[theta_id, h_g_id] = find(infeasible'<1, 1);


% if all infeasible: error message
if isempty(h_g_id)
  errorStr = 'No feasible landing gear positions found, adjust cg range, aux spar, nosegearloading setting or stowage';
  
  PCtCGfwd = int2str( round(CGfwd*100) );
  PCtCGaft = int2str( round(CGaft*100) );
  if CGfwd < 0 || CGaft > 1
    errorStr2 = ['\n CGs infeasible: from ' PCtCGfwd ' to ' PCtCGaft ' pct mac'];
    errorStr = strcat(errorStr, errorStr2);
  end
  
  obj.showMessage(errorStr);
  obj.showMessage('Class2WeightEstimation landing gear estimate is used');
  obj.Results.UseClassTwo = true;
else
  obj.Results.UseClassTwo = false;
end

if ~obj.Results.UseClassTwo
  h_g = h_gs(h_g_id);

  i = h_g_id;
  j = theta_id;


  MainGearLength = MainGearLength(i,j);

  NoseGearNWheels = 2;
  NoseGearPosition = [xNoseGear(i,j) 0 zRef-h_g];
  fuseFwdIndex = find( xfuseBottomCurve > NoseGearPosition(1), 1, 'first' );
  NoseBogieTopStrut = NoseGearPosition;
  NoseBogieTopStrut(3) = zfuseBottomCurve(fuseFwdIndex);
  NoseGearLength = abs(NoseGearPosition(3) - NoseBogieTopStrut(3));

  SStrutYZPlaneAngle = 30; % between strut and vertical
  SStrutCylPcnt = 0.5;
  SStrutCylL = SStrutCylPcnt * NoseGearLength;

  % NoseBogieTopStrut = MainGearPosition(3,:) + [0 0 h_g];
  NoseBogieSStrutCylCxx = NoseBogieTopStrut - [0 0 SStrutCylL];
  NoseBogieSStrutSparCxx(1) = NoseBogieTopStrut(1) + SStrutCylL * tand(SStrutYZPlaneAngle);
  NoseBogieSStrutSparCxx(2) = NoseBogieTopStrut(2) - SStrutCylL * tand(SStrutYZPlaneAngle);
  NoseBogieSStrutSparCxx(3) = NoseBogieTopStrut(3) + 0.5*NoseGearLength;
  NoseBogieDStrutSparCxx = NoseBogieSStrutSparCxx;
  NoseBogieDStrutSparCxx(2) = NoseBogieTopStrut(2) + abs(NoseBogieSStrutSparCxx(2) - NoseBogieTopStrut(2));

  % find structural feasible gear location on the wing (between rear spar and
  % aux spar, or on rear spar
  RearSparX = interp1(wingRearSparY(1:NRearSparPts), wingRearSparX(1 : NRearSparPts), yMainGear(i,j));


  % main gear positions
  MainGearPosition(1,:) = [xWingMainGear(i,j) yMainGear(i,j) zRef-h_g];
  MainGearPosition(2,:) = MainGearPosition(1,:) .* [1 -1 1];

  % Positioning for aircraft with more than 2 main bogies

  if wingNSpars == 3 && yMainGear(i,j) < wingAuxSparY(1)
    AuxSparX = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1 : NAuxSparPts), yMainGear(i,j));
    MaxGearSparCxxZ = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparZ(1 : NAuxSparPts,2), yMainGear(i,j));
  %   MainGearLonPosition = AuxSparX - 0.1 * (AuxSparX - RearSparX);
    MainGearLonPosition = interp1(wingAuxSparY(1:NAuxSparPts), wingAuxSparX(1 : NAuxSparPts), fuseWidth/2*0.8);

    SparX = wingAuxSparX(1:NAuxSparPts);
    SparY = wingAuxSparY(1:NAuxSparPts);
    SparZ = mean(wingAuxSparZ(1:NAuxSparPts,:), 2);
  else
  %   MainGearLonPosition = RearSparX;
    MainGearLonPosition = interp1(wingRearSparY(1:NRearSparPts), wingRearSparX(1 : NRearSparPts), fuseWidth/2*0.8);
    MaxGearSparCxxZ = interp1(wingRearSparY(1:NRearSparPts), wingRearSparZ(1 : NRearSparPts,2), yMainGear(i,j));

    SparX = wingRearSparX(1:NRearSparPts);
    SparY = wingRearSparY(1:NRearSparPts);
    SparZ = mean(wingRearSparZ(1:NRearSparPts,:), 2);
  end

  if TotalNStruts == 3
    MainGearPosition(1,1) = MainGearLonPosition;
    dxBogies = (xMainGear(i,j)-MainGearLonPosition)*3;
    MainGearPosition(2,:) = MainGearPosition(1,:) .* [1 -1 1];
    MainGearPosition(3,:) = [xMainGear(i,j)+2/3*dxBogies 0 zRef-h_g];
  elseif TotalNStruts == 4
    MainGearPosition(1,1) = MainGearLonPosition;
    dxBogies = (xMainGear(i,j)-MainGearLonPosition)*2;
    MainGearPosition(2,:) = MainGearPosition(1,:) .* [1 -1 1];
    MainGearPosition(3,:) = [xMainGear(i,j)+0.5*dxBogies 0 zRef-h_g];
    MainGearPosition(4,:) = MainGearPosition(3,:);
    % after bogie determination the lateral position is determined
  end

  theta = thetas(theta_id);
  if TotalNStruts > 2
    % find the scrape angle from the fuselage bogie
    MostAftBogie = 3;
  else
    MostAftBogie = 1;
  end
  AftCurveId = find(xfuseBottomCurve > MainGearPosition(MostAftBogie,1),1);
  for m = AftCurveId:length(xfuseBottomCurve)
    fuseAftScrape = atand(polyval(polyder(py), xfuseBottomCurve(m)));
    theta = atand( abs(zfuseBottomCurve(m)-MainGearPosition(MostAftBogie,3)) / ...
      abs(xfuseBottomCurve(m)-MainGearPosition(MostAftBogie,1)) );
    if theta < fuseAftScrape || m == length(xfuseBottomCurve)
      xTailbumper = xfuseBottomCurve(m);
      zTailbumper = zfuseBottomCurve(m);
      break
    end
  end
  obj.Results.theta = theta;


  obj.Results.MainGear.Height = h_g;
  obj.Results.RearSparX = RearSparX;
  obj.Results.MainGear.MaxGearSparCxxZ = MaxGearSparCxxZ;
  if wingNSpars == 3
    obj.Results.AuxSparX = AuxSparX;
  end

  obj.Results.thetaLOF = thetaLOF(i,j);
  obj.Results.ADG = ADG(i);


  if h_g > 3 && displayWarnings
    obj.showMessage('Gear height needed seems large, check Fuselage TailShapeFactor or NoseGear loading setting');
  end

  if xNoseGear_max(i,j) < xNoseGear_min(i,j) && displayWarnings
    obj.showMessage('Check Wing position w.r.t. Fuselage');
  end

  % end
  % roll during take-off and landing


  % roll angle for wing tip clearance [deg], min 5 deg
  % Phi_wing = atand( abs(obj.wingTipTE(3)-obj.wingRootTE(3)) / abs(obj.wingTipTE(2)-obj.wingRootTE(2))...
  %   + MainGearLength / (obj.wingTipTE(2) - 0.5*MainGearTrack(i,j)) ...
  %   - tand(theta) * tand(wingQuarterChordSweep) );
  % Torenbeek eq 10.5 p. 350
  Phi_wing = atand( (abs(wingTipTE(3)-wingGearTE(3)) + (MainGearLength+e_s) -  tand(theta)*abs(wingTipTE(1)-xWingMainGear(i,j))) / (wingTipTE(2) - yMainGear(i,j)) );

  % Raymer p. 62

  if ~AllFuseEngines
    Gamma_nacelle = zeros(noRightWingEngines,1);
    Lambda_nacelle = zeros(noRightWingEngines,1);
    Phi_nacelle = zeros(noRightWingEngines,1);

    for k = 1:noRightWingEngines
      % nacelles clearance, Phi should be min 5 deg
      Gamma_nacelle(k) = atand( (hNacelle(i,1,k) - 0.15) / (enginepositions_right(k,2) - yMainGear(i,j)) ); % ~6 inch clearance
      Lambda_nacelle(k) = atand( ((enginepositions_right(k,1) + engineLength(k) / 2) - xWingMainGear(i,j)) ...
        / (enginepositions_right(k,2) - yMainGear(i,j)) );

      if Lambda_nacelle(k) < 0
        % engine in front of mlg
        Phi_nacelle(k) = Gamma_nacelle(k);
      else
        % engine behind mlg, pitch will move the nacelle downwards
        Phi_nacelle(k) = atand( tand(Gamma_nacelle(k)) - tand(theta) * tand(Lambda_nacelle(k)) );
      end
    end
    obj.Results.Phi_nacelle = Phi_nacelle(1);
  end

  % estimate of nose wheel track [m], only used here. In designBogies better estimate is made
  NoseGearTrack = 0.5;

  % angle between ac centerline and the line connecting the center of the
  % nose and main assembly
  delta = atand( (MainGearTrack(i,j) - NoseGearTrack) / (2 * (l_m(i,j) + l_n(i,j))) );

  % sideways turnover angle, determines limit min mlg track
  xx = NoseGearTrack / (2 * tand(delta));
  Psi = atand( hCG(i) / ((l_n(i,j) + xx) * sind(delta)) ); % max = 63 deg for land based

  % braking and steering qualities
  % Currey p. 29
  % nosegear located as far as possible forward, F_n minimal
  F_m_CGaft = (MainGearwheelbase(i,j) - l_m(i,j)) / MainGearwheelbase(i,j); % [percent of W] total main gear load
  F_m_CGfwd = ((l_l(i,j) + l_m(i,j)) - l_m(i,j)) / MainGearwheelbase(i,j);
  F_n_CGaft = (MainGearwheelbase(i,j) - l_n(i,j)) / MainGearwheelbase(i,j); % min nose gear load, min 0.06 max 0.2
  F_n_CGfwd = (MainGearwheelbase(i,j) - l_l(i,j)) / MainGearwheelbase(i,j); % max nose gear load, typical 0.08-0.15, min 0.06 max 0.2

  % dynamic loading: max braking nose gear load
  % needed for tyre selection

  F_n_max_braking = F_n_CGfwd + (10 * hCG(i)) / (32.2 * MainGearwheelbase(i,j)); % [percent of W]


  % ground operations characteristics
  % min turning radius (from turn center to outer main gear)
  beta = 60; % typical
  r_180turn = MainGearwheelbase(i,j) * tand( 90 - beta ) + MainGearTrack(i,j) / 2; % [m]

  % for large aircraft sometimes required to make 180 deg turn on a runway
  % source: Currey, p. 62


  % === centre line guidance taxiing ===
  % determines upper limit on the wheelbase and track

  %   obtains the required runway width based on FAA regulations
  %   ADG Aircraft Design Group, V_app approach speed [knots]
  %   beta max. steering angle [deg]
  %
  %   source: FAA Advisory Circular No. 150/5300-13A, http://www.faa.gov/airports/resources/
  %    advisory_circulars/index.cfm/go/document.current/documentNumber/150_5300-13/
  %   page 13

  runwaywidths = ft2m( [60  75  100 150 NaN NaN
                        60  75  100 150 NaN NaN
                        100 100 150 150 150 200
                        100 100 150 150 150 200
                        100 100 150 150 150 200]);

  Vapp = ms2kts(Vapp); % [knots]

  if Vapp < 91
    AAC = 1;
  elseif Vapp >= 91 && Vapp < 121
    AAC = 2;
  elseif Vapp >= 121 && Vapp < 141
    AAC = 3;
  elseif Vapp >= 141 && Vapp < 166
    AAC = 4;
  elseif Vapp >= 166
    AAC = 5;
  end

  runwaywidth = runwaywidths(AAC, ADG(i));

  % taxiing requirements

  R = ft2m([NaN  NaN 100 150 150 170]);
  F = ft2m([NaN  NaN 55  80  85  85]);
  S = ft2m([NaN  NaN 10  15  15  20]);

  wheelbase_max = sind(beta) * R(ADG(i));
  track_mlg_max = ( -F(ADG(i)) - S(ADG(i)) + sqrt(R(ADG(i))^2  + wheelbase_max^2) ) * 2;


  % === end centre line guidance taxiing ===




  if l_n(i,j) + l_m(i,j) > wheelbase_max && displayWarnings
    obj.showMessage('wheelbase too large for taxiing');
  end

  if 2 * yMainGear(i,j) > track_mlg_max && displayWarnings
    obj.showMessage('track too large for taxiing');
  end

  if (r_180turn * 2) > runwaywidth && displayWarnings
    % turn radius too high
    % problem might be solved by main gear steering
    obj.showMessage('turn radius too high');
  end

  obj.h_g = h_g;
  obj.F_n_CGfwd = F_n_CGfwd;
  obj.F_m_CGaft = F_m_CGaft;
  obj.MainGearPosition = MainGearPosition;
  obj.MainGearLength = MainGearLength;
  obj.NoseGearPosition = NoseGearPosition;
  obj.NoseGearLength = NoseGearLength;
  obj.NoseGearNWheels = NoseGearNWheels;
  obj.NoseBogieSStrutCylCxx = NoseBogieSStrutCylCxx;
  obj.NoseBogieSStrutSparCxx = NoseBogieSStrutSparCxx;
  obj.NoseBogieDStrutSparCxx = NoseBogieDStrutSparCxx;
  obj.SparX = SparX;
  obj.SparY = SparY;
  obj.SparZ = SparZ;


  obj.Results.Phi_wing = Phi_wing;
  obj.Results.SidewaysTurnoverAngle = Psi;
  obj.Results.MainGear.LoadCGaft = F_m_CGaft;
  obj.Results.MainGear.LoadCGfwd = F_m_CGfwd;
  obj.Results.NoseGear.LoadCGaft = F_n_CGaft;
  obj.Results.NoseGear.LoadCGfwd = F_n_CGfwd;
  obj.Results.NoseGear.LoadMaxBraking = F_n_max_braking;

  if obj.debug
    % positioning

    obj.Results.MainGear.MainGearPosition = MainGearPosition;
    obj.Results.MainGear.MainGearLength = MainGearLength;

    obj.Results.NoseGear.NoseGearPosition = NoseGearPosition;
    obj.Results.NoseGear.NoseGearLength = NoseGearLength;
    obj.Results.theta = thetas(theta_id);
    obj.Results.thetaLOF = thetaLOF(h_g_id,theta_id);
    if ~AllFuseEngines
      obj.Results.NacelleHeight = hNacelle(h_g_id,1,1);
    end
    obj.Results.ADG = ADG(h_g_id);

    obj.Results.NoseGear.xNLG_min = xNoseGear_min(h_g_id,theta_id);
    obj.Results.NoseGear.xNLG_max = xNoseGear_max(h_g_id,theta_id);
    obj.Results.MainGear.xMLG_min_pitchi = xMainGear_min_pitch(h_g_id,theta_id);
    obj.Results.MainGear.xMLG_min_TD = xMainGear_min_td(h_g_id,theta_id);
    obj.Results.MainGear.xMLGstrutMac = (xWingMainGear(h_g_id,theta_id) - equivalentWing.MACLEPosition(1)) / equivalentWing.MAC; % typical 0.5 - 0.55 [% mac]
    obj.Results.MainGear.yMLG_min_engineclearance = yMainGear_min_engineclearance(h_g_id,theta_id);
    obj.Results.MainGear.yMainGear_min_gearscollide = yMainGear_min_gearscollide(h_g_id,theta_id);
    obj.Results.MainGear.yMLG_min_stability = yMainGear_min_stability(h_g_id,j);
    obj.Results.MainGear.yMLG_min_tipclearance = yMainGear_min_tipclearance(h_g_id,theta_id);
  end
end

end
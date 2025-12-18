function [MainGearPart,NoseGearPart] = designBogies(obj,WR)

% Hardcoded values
minTyreLoad = lb2kg(800);   % database tyre loads range [kg]
maxTyreLoad = lb2kg(74950);

load PositionLandingGearData
TyresData = Tyres.data;
TyresTxt = Tyres.textdata;
WheelsData = Wheels.data;
WheelsTxt = Wheels.textdata;

% === conversion factors from metric to imperial units ===
xpound = 2.2046225;               % kg to lbs
xpoundf = 1 / 32.174049;          % lbs to lbf
xinch = 1 / 0.0254;               % meter to inch

zRef = obj.zRef;

% === get landing gear xml input ===

TotalNStruts = obj.ModuleInput.NumStruts;  % main gear
MainGearStowage = obj.ModuleInput.MainGearStowage;
MainGearStowageWidth = obj.ModuleInput.MainGearStowageWidth;
fuseFairingHeight = obj.ModuleInput.FuselageFairingHeight;
NoseGearStowage = obj.ModuleInput.NoseGearStowage;
 
TyreLoadSF = obj.ModuleInput.TyreLoadSF; % tyre load safety factor

MinSelectedAirportFlex = obj.ModuleInput.MinSelectedAirportFlex;
MinSelectedAirportRigid = obj.ModuleInput.MinSelectedAirportRigid;
HeatsinkMaterial = obj.ModuleInput.HeatsinkMaterial;

mainWing = obj.Aircraft.findPart('MainWing');
fusePart = obj.Aircraft.findPart('Fuselage');
fuseFloorZPosition = 0; % pax floor

xMainGearStowageFwd = MainGearStowage(1) * fusePart.Length;
xMainGearStowageAft = MainGearStowage(2) * fusePart.Length;
zMainGearStowageTop = fuseFloorZPosition;
zMainGearStowageBottom = zRef - fuseFairingHeight;
MainGearStowageWidth = MainGearStowageWidth * fusePart.Width;
xNoseGearStowageFwd = NoseGearStowage(1) * fusePart.Length.Lengthth;
xNoseGearStowageAft = NoseGearStowage(2) * fusePart.Length;

PlotRetractedGear = obj.Controller.getSetting('PlotRetractedGear');

% === get variables from aircraft ===

MRM = WR.HarmonicMission.MRM; % maximum gross weight [kg]
MTOM = WR.HarmonicMission.MTOM; % maximum gross weight [kg]
LandingM = WR.HarmonicMission.MLM; % [kg]
DesignLandingM = WR.HarmonicMission.DLM;

ATM = Atmosphere(0);

% results from findLowestLandingGear
h_g = obj.h_g;
F_n_CGfwd = obj.F_n_CGfwd;
F_m_CGaft = obj.F_m_CGaft;
MainGearPosition = obj.MainGearPosition;
MainGearLength = obj.MainGearLength;
NoseGearPosition = obj.NoseGearPosition;
NoseGearLength = obj.NoseGearLength;
NoseGearNWheels = obj.NoseGearNWheels;
NoseBogieSStrutCylCxx = obj.NoseBogieSStrutCylCxx;
NoseBogieSStrutSparCxx = obj.NoseBogieSStrutSparCxx;
NoseBogieDStrutSparCxx = obj.NoseBogieDStrutSparCxx;
SparX = obj.SparX;
SparY = obj.SparY;
SparZ = obj.SparZ;

% === tyre and bogie selection ===

% Load required data
%  this includes the tyre, wheels, rigid and flex airport PCN database
%  source of this data is from:
%  - tyredata.csv
%  - wheeldata.csv
%  - pcnrigidairports.csv
%  - pcnflexairports.csv

% cd 'External/FlotationAnalysis'

if isnumeric(MinSelectedAirportFlex)
  PCNFlexSelectedAirport = [MinSelectedAirportFlex 4];
else
  PCNFlexSelectedAirport = PCNFlexAirports.data( ...
    find( strcmpi(MinSelectedAirportFlex, PCNFlexAirports.textdata(:,1)) ) ...
      - 1, :);
end
if isnumeric(MinSelectedAirportRigid)
  PCNRigidSelectedAirport = [MinSelectedAirportRigid 4];
else
  PCNRigidSelectedAirport = PCNRigidAirports.data( ...
    find( strcmpi(MinSelectedAirportRigid, PCNRigidAirports.textdata(:,1)) ) ...
      - 1, :);
end




if TotalNStruts > 4
  error('Initiator:argChk', 'Number of struts higher than 4 not supported');
end



% Tyre load if the total number of bogies is one
MainGearLoad =  MRM * F_m_CGaft * 1.07; % [kg], safety factors source Currey
% an extra growth factor of 25 % needs to be possible by increasing the
% number of plies of the tyre, PR should at least be 2 lower than max

% each element represents a bogietype defined in the for loop further below
WheelsPerStrut = [1 2 2 3 4 4 6 8]; % wheels per strut for each bogie layout
NRows = [1 1 2 1 2 1 3 2]; % a row is in spanwise direction
NWheelsPerRow = [1 2 1 3 2 4 2 4];

HalfNStruts = TotalNStruts / 2;


if TotalNStruts < 3
  TotalNWheels = WheelsPerStrut * TotalNStruts;
  NGearGroups = 1;
  NStruts = TotalNStruts;
else
  % TotalNumWheels matrix represents wing bogie types [1 2 3 4 5 6 7 8 1 2 3 ...]
  % + fuselage bogie types [1 1 1 1 1 1 1 1 2 2 2 ...]
  
  if TotalNStruts == 3
    TotalNWheels = repmat(WheelsPerStrut',1,8) + repmat(WheelsPerStrut,8,1) * (TotalNStruts - 1);
  elseif TotalNStruts == 4
    TotalNWheels =  (repmat(WheelsPerStrut',1,8) + repmat(WheelsPerStrut,8,1)) * HalfNStruts;
  end
  NGearGroups = 2;
  NStruts(2) = floor(HalfNStruts); % fuselage group
  NStruts(1) = TotalNStruts - NStruts(2); % wing group
end

NBogieTypes = numel(TotalNWheels);
TotalNWheelsP = reshape(TotalNWheels',NBogieTypes,1);
TyreLoad = MainGearLoad ./ TotalNWheelsP;


% assuming cylinder wall thickness = 1.15 * piston radius [m] Currey p. 99
StrutCylinderRadius = sqrt(( (F_m_CGaft * MRM / NStruts(end) * xpound) / 1500 / xinch^2 ) / pi) * 1.15;

initmat = zeros(NBogieTypes,1);
TyreId = initmat;
infeasible = initmat;
tyreRatedLoad = initmat;
tyreWeight = initmat;
tyrePressure = initmat;
tyreDiameter = initmat;
tyreStaticDiameter = initmat;
tyreWidth = initmat;
tyre = cell(NBogieTypes,1);
rimWidth = initmat;
rimDiameter = initmat;
rimFlangeHeight = initmat;
WingBogieType = initmat;
WingBogieNWheels = initmat;
FuseBogieType = initmat;
FuseBogieNWheels = initmat;

bogie_wb_tot = zeros(NBogieTypes,NGearGroups);
bogie_tt_tot = zeros(NBogieTypes,NGearGroups);
MainGearRetractionAngle = zeros(NBogieTypes,3,NGearGroups);
BogieStowedPosition = zeros(NBogieTypes,3,NGearGroups);
MainGearStowedOrientation = zeros(NBogieTypes,3,NGearGroups);
PcntOnMainGears = zeros(NBogieTypes,2);
% bogie_tt = initmat;
% bogie_wb = initmat;
ACNsRigid = zeros(4,NBogieTypes);
ACNsFlex = ACNsRigid;

for i = 1:NBogieTypes

  if (TyreLoad(i) <= maxTyreLoad && TyreLoad(i) >= minTyreLoad)

    % select the tyre with almost the same rated load (25% higher to allow
    % aircraft growth without changing tyres)
    % assuming all main gear tyres of the same type
    % tyre index is the row number + 1 in the tyres.csv data file
    [~, TyreId(i)] = min( abs(TyresData(:, 3) - (TyreLoad(i)*TyreLoadSF * xpound)) );
    ithTyreId = TyreId(i);
    tyrePressure(i) = psi2pa(TyresData(ithTyreId, 4)) / 1000; % [kPa]
    tyreDiameter(i) = TyresData(ithTyreId, 7) / xinch; % [m]
    tyreStaticDiameter(i) = TyresData(ithTyreId, 9) * 2 / xinch; % [m]
    tyreWidth(i) = TyresData(ithTyreId, 8) / xinch; % [m]
    tyreRatedLoad(i) = TyresData(ithTyreId, 3); % [lbs]
    tyrePressure(i) = psi2pa(TyresData(ithTyreId, 4)) / 1000; % [kPa]
    tyreWeight(i) = TyresData(ithTyreId, 6); % [lbs]
    tyre(i) = TyresTxt(ithTyreId+1, 1);
    
    
    % -- gear clearances --
    % source: Torenbeek 10.5.2, p. 361
    
    TyreGrownWidth = 1.04 * tyreWidth(i); % [m]
    TyreGrownDiameter = 1.10 * tyreDiameter(i);
    TwinTT = 1.18 * TyreGrownWidth;
    
    Vlof = sqrt(WR.HarmonicMission.MTOM*ATM.Gravity / ...
               (0.5*ATM.Density*obj.Aircraft.PerformanceParameters.CLmaxTakeOff*obj.Aircraft.Reference.Area));
    % Torenbeek figure 10-17:
    TyreRadialClearance = (0.4 + (1.3307e-6 * (Vlof / 0.44704)^2 - 3.6904e-5 * ...
      (Vlof / 0.44704) + .001779) * TyreGrownWidth * xinch) / xinch;
    TyreLatClearance =  (0.23 + 0.0204 * TyreGrownWidth * xinch) / xinch;
    
    TandemWB = 1.1*TyreGrownDiameter + 2 * TyreRadialClearance; % increased wb
    DualTT = 2 * StrutCylinderRadius + 2 * TyreLatClearance + tyreWidth(i);
    DualTandemTT = 2.2 * TyreGrownWidth; % torenbeek uses factor 1.8
    TripleTT = 2 * StrutCylinderRadius + 4 * TyreLatClearance + 2 * tyreWidth(i);
    DualTwinTT = (DualTT * 0.5 + TwinTT) * 2;
    DualTwinTandemTT = (DualTandemTT * 0.5 + TwinTT) * 2;
    TriTwinTandemTT = DualTandemTT * 1.35;
    
    
    % -- end gear clearances --
    
    
    rimWidth(i) = WheelsData(ithTyreId, 1); % [in]
    rimDiameter(i) = WheelsData(ithTyreId, 2); % [in]
    rimFlangeHeight(i) = WheelsData(ithTyreId, 3); % [in]

    % k = 1 represents the bogies attached to the wing (outboard bogies)
    % k = 2 represents the bogie(s) attached to the fuselage (inboard)
    % wheels_x and wheels_y [m] bogie wheels centre position
    for k = 1:NGearGroups
      
      if k == 1 % wing group
        BogieType = i - ( ceil(i / numel(WheelsPerStrut)) - 1) * numel(WheelsPerStrut);
        NWheelsPerStrut = WheelsPerStrut(BogieType);
        
        WingBogieType(i) = BogieType;
        WingBogieNWheels(i) = NWheelsPerStrut;
      else % fuselage group
        BogieType = ceil(i / numel(WheelsPerStrut));
        NWheelsPerStrut = WheelsPerStrut(BogieType);
        
        FuseBogieType(i) = BogieType;
        FuseBogieNWheels(i) = NWheelsPerStrut;
      end

      if BogieType == 1 % single
        wheels_y = 0;
        wheels_x = 0;
        bogie_tt_tot(i,k) = 0;
        bogie_wb_tot(i,k) = 0;

      elseif BogieType == 2  % dual
        wheels_y = [0 DualTT];
        wheels_x = [0 0];
        bogie_tt_tot(i,k) = DualTT;
        bogie_wb_tot(i,k) = 0;

      elseif BogieType == 3 % tandem
        wheels_y = [0
                    0];
        wheels_x = [0
                    TandemWB];
        bogie_tt_tot(i,k) = 0;
        bogie_wb_tot(i,k) = TandemWB;

      elseif BogieType == 4 % triple
        wheels_y = [-TripleTT*0.5 0 TripleTT*0.5];
        wheels_x = [0 0 0];
        bogie_tt_tot(i,k) = TripleTT;
        bogie_wb_tot(i,k) = 0;

      elseif BogieType == 5 % dual tandem
        wheels_y = [0 DualTandemTT
                    0 DualTandemTT];
        wheels_x = [0        0
                    TandemWB TandemWB];
        bogie_tt_tot(i,k) = DualTandemTT;
        bogie_wb_tot(i,k) = TandemWB;

      elseif BogieType == 6	% dual twin
        wheels_y = [-DualTwinTT*0.5 -DualTT*0.5 DualTT*0.5 ...
          DualTwinTT*0.5];
        wheels_x = [0 0 0 0];

        bogie_tt_tot(i,k) = DualTwinTT;
        bogie_wb_tot(i,k) = 0;
      elseif BogieType == 7 % tri-twin tandem
        wheels_y = [0 TriTwinTandemTT
                    0 TriTwinTandemTT
                    0 TriTwinTandemTT];
        wheels_x = [-TandemWB  -TandemWB
                    0          0
                    TandemWB   TandemWB];
        bogie_tt_tot(i,k) = TriTwinTandemTT;
        bogie_wb_tot(i,k) = TandemWB * 2;

      elseif BogieType == 8 % dual twin tandem
        wheels_y = [-DualTwinTandemTT*0.5 -DualTandemTT*0.5 ...
          DualTandemTT*0.5 DualTwinTandemTT*0.5
                    -DualTwinTandemTT*0.5 -DualTandemTT*0.5 ...
          DualTandemTT*0.5 DualTwinTandemTT*0.5];
        wheels_x = [0        0        0        0
                    TandemWB TandemWB TandemWB TandemWB];
        bogie_tt_tot(i,k) = DualTwinTandemTT;
        bogie_wb_tot(i,k) = TandemWB;
      end


      % for each bogie configuration
      % stowage requirement
      % finds the location of the bogie bounding box for each stowage angle

      BoxL = bogie_wb_tot(i,k) + tyreDiameter(i);
      BoxW = bogie_tt_tot(i,k) + tyreWidth(i);

      % [x y z]
      BogieBoundBox = [BoxL*0.5  -BoxW*0.5 (-MainGearLength+tyreDiameter(i))
                       BoxL*0.5  BoxW*0.5  (-MainGearLength+tyreDiameter(i))
                       BoxL*0.5  BoxW*0.5  -MainGearLength
                       BoxL*0.5  -BoxW*0.5 -MainGearLength
                       -BoxL*0.5 -BoxW*0.5 (-MainGearLength+tyreDiameter(i))
                       -BoxL*0.5 BoxW*0.5  (-MainGearLength+tyreDiameter(i))
                       -BoxL*0.5 BoxW*0.5  -MainGearLength
                       -BoxL*0.5 -BoxW*0.5 -MainGearLength];

      if k == 1  % wing bogie retraction
        MainGearRetractionAngle(i,1,k) = 90 - asind( (MainGearPosition(1,3) + MainGearLength ...
          - zMainGearStowageBottom) / sqrt(MainGearLength^2 + (BoxW * 0.5 + ...
          TyreLatClearance)^2) ) + ...
          atand( (BoxW * 0.5 + TyreLatClearance) / MainGearLength );
%         MainGearRetractionAngle(i,1,k) = 90 - acosd( (MainGearPosition(1,2) ...
%           - MainGearStowageWidth/2) / sqrt((MainGearLength - tyreDiameter(i))^2 + (BoxW * 0.5 + ...
%           TyreLatClearance)^2) ) + ...
%           atand( (BoxW * 0.5 + TyreLatClearance) / MainGearLength );
%         MainGearRetractionAngle(i,1,k) = 90 - atand( (MainGearPosition(1,3) + MainGearLength ...
%           - zMainGearStowageBottom) / (MainGearPosition(1,2) - MainGearStowageWidth/2) ) + ...
%           atand( (BoxW * 0.5 + TyreLatClearance) / MainGearLength );

        BogieBoundBoxStowed = (rotx(-MainGearRetractionAngle(i,1,k)) * BogieBoundBox')' + ...
          repmat((MainGearPosition(1,:) + [0 0 MainGearLength]), 8, 1);

        BogieStowedPosition(i,:,k) = (rotx(-MainGearRetractionAngle(i,1,k)) * [0 0 -MainGearLength]')' + ...
          MainGearPosition(1,:) + [0 0 MainGearLength];
        MainGearStowedOrientation(i,1,k) = MainGearRetractionAngle(i,1,k);

        BogieBoundBoxStowedMax = max(BogieBoundBoxStowed);
        BogieBoundBoxStowedMin = min(BogieBoundBoxStowed);

        if BogieBoundBoxStowedMax(1) < xMainGearStowageAft && ...
            BogieBoundBoxStowedMin(1) > xMainGearStowageFwd && ...
            BogieBoundBoxStowedMin(2) > 0 && ...
            BogieBoundBoxStowedMax(3) < zMainGearStowageTop
        else%BogieBoundBoxStowedMax(2) < MainGearStowageWidth*0.5 && ...
          % bogie cannot be stowed
          infeasible(i) = infeasible(i) + 64;
        end
      else  % fuselage bogie retraction
        % assuming fuselage bogie rotates about attachment point pax floor
        MainGearRetractionAngle(i,2,k) = asind((fuseFloorZPosition - zMainGearStowageBottom ...
          - TyreLatClearance) / (MainGearLength - tyreDiameter(i)/2));
        
        BogieStowedPosition(i,:,k) = (roty(MainGearRetractionAngle(i,2,k)) * [0 0 -MainGearLength]')' + ...
          MainGearPosition(3,:) + [0 0 MainGearLength];
        MainGearStowedOrientation(i,2,k) = 0;
        
        % lateral position of 2 fuselage bogies
        if TotalNStruts == 4

          % 10 pct cleareance from the side
          MainGearFuseBogieWidth = (bogie_tt_tot(i,k) + tyreWidth(i)) * 0.1;
          if MainGearStowageWidth < 2*MainGearFuseBogieWidth
            infeasible(i) = 128;
          end

          % position more inboard
          yMainGearFuse = MainGearStowageWidth / 2 - MainGearFuseBogieWidth / 2 ...
            - (MainGearStowageWidth / 2 - MainGearFuseBogieWidth) * 0.2;
          MainGearPosition(3,2) = yMainGearFuse;
          MainGearPosition(4,2) = -yMainGearFuse;
        end
      end



    %       Nbeta = 9;
    %       beta = 0:90/Nbeta:90;
    %       for l = 2:Nbeta
    %         BogieBoundBox(:,:,l) = (rotx(-beta(l)) * BogieBoundBox(:,:,1)')';
    %         BogieBoundBoxPos = BogieBoundBox(:,:,l) + Position_MLG;
    %         % if one bogie position fits in the stowage then feasible
    %       end
      if ~infeasible(i)
        % flotation requirement

        PcntOnMainGears(i,k) = F_m_CGaft * NWheelsPerStrut * NStruts(k) / TotalNWheelsP(i);

        ACNsFlex(1:4,i) = flexACN(MTOM, PcntOnMainGears(i,k) * 100, NStruts(k), NWheelsPerStrut, ...
          tyrePressure(i), wheels_x*100, wheels_y*100, bogie_tt_tot(i,k)*100, bogie_wb_tot(i,k)*100)';
        % ACN for subgrade category [D C B A]
        
        % if ACN <= PCN means unrestricted MTOW
        if ACNsFlex(5-PCNFlexSelectedAirport(2), i) > PCNFlexSelectedAirport(1)
          infeasible(i) = infeasible(i) + 4;
        end

        if ~infeasible(i)
          ACNsRigid(1:4,i) = rigidACN(MTOM, PcntOnMainGears(i,k) * 100, NStruts(k), NWheelsPerStrut, ...
            tyrePressure(i), wheels_x*100, wheels_y*100)';
          % ACN for subgrade category [D C B A]
          
          % if ACN <= PCN means unrestricted MTOW
          if ACNsRigid(5-PCNRigidSelectedAirport(2), i) > PCNRigidSelectedAirport(1)
            infeasible(i) = infeasible(i) + 16;
          end
        end
      end
      
    end
  else
    % tyre load too high
    infeasible(i) = infeasible(i) + 1;
  end
end

% cd ../..

% main gear side and drag strut positions
SStrutYZPlaneAngle = 45; % between strut and vertical
SStrutCylPcnt = 0.5; % pct of gear length from top
SStrutCylL = SStrutCylPcnt * MainGearLength;
DStrutAngle = 10; % between strut and vertical

WingBogieTopStrut = MainGearPosition(1,:) + [0 0 MainGearLength];
WingBogieSStrutCylCxx = WingBogieTopStrut - [0 0 SStrutCylL];
WingBogieSStrutSparCxx(2) = WingBogieTopStrut(2) - SStrutCylL * tand(SStrutYZPlaneAngle);
WingBogieSStrutSparCxx(3) = interp1(SparY, SparZ, WingBogieSStrutSparCxx(2));
WingBogieSStrutSparCxx(1) = interp1(SparY, SparX, WingBogieSStrutSparCxx(2));
WingBogieDStrutSparCxx = MainGearPosition(1,:) + [-tand(DStrutAngle)*0.5 0 1]*MainGearLength;

if NGearGroups == 2
  % length is here from ground to pax floor, h_g is from ground to belly
%   FuseBogieLength = abs(MainGearPosition(3,3) - fuseFloorZPosition);
  FuseBogieLength = h_g;
  
  SStrutYZPlaneAngle = 45; % between strut and vertical
  SStrutCylL = SStrutCylPcnt * h_g*1.2;
  
  % assuming forward retraction fuselage bogie
  FuseBogieTopStrut = MainGearPosition(3,:) + [0 0 h_g];
  FuseBogieSStrutCylCxx = FuseBogieTopStrut - [0 0 SStrutCylL];
  FuseBogieSStrutSparCxx(1) = FuseBogieTopStrut(1) + SStrutCylL * tand(SStrutYZPlaneAngle);
  FuseBogieSStrutSparCxx(2) = FuseBogieTopStrut(2) - SStrutCylL * tand(SStrutYZPlaneAngle);
  FuseBogieSStrutSparCxx(3) = FuseBogieTopStrut(3) + 0.5 * FuseBogieLength;
  FuseBogieDStrutSparCxx = FuseBogieSStrutSparCxx;
  FuseBogieDStrutSparCxx(2) = FuseBogieTopStrut(2) + abs(FuseBogieSStrutSparCxx(2) - FuseBogieTopStrut(2));
end

% select bogie layout with min number of wheels for creating parts
TotalNWheelsFeasible = ~infeasible .* TotalNWheelsP;
TotalNWheelsFeasible(TotalNWheelsFeasible == 0) = NaN;
[~, MinNWheelsSolution] = min(TotalNWheelsFeasible);

% only calculate with feasible wing bogies
[bogieIds,~] = find(infeasible == 0);

obj.Results.MainGear.FeasibleBogies = bogieIds;
obj.Results.MainGear.TotalNWheelsFeasible = TotalNWheelsFeasible(bogieIds);
% nth feasible solution:
obj.Results.MainGear.MinNWheelsSolution = find(bogieIds == MinNWheelsSolution);

obj.Results.MainGear.ACNsFlex = ACNsFlex(:,bogieIds);
obj.Results.MainGear.ACNsRigid = ACNsRigid(:,bogieIds);
obj.Results.MainGear.WingBogiePositionRight = MainGearPosition(1,:);
obj.Results.MainGear.WingBogieLength = MainGearLength;
obj.Results.MainGear.WingBogiePcntLoad = PcntOnMainGears(bogieIds,1);
obj.Results.MainGear.WingBogieTyreTrack = bogie_tt_tot(bogieIds,1);
obj.Results.MainGear.WingBogieWheelBase = bogie_wb_tot(bogieIds,1);
obj.Results.MainGear.WingBogieType = WingBogieType(bogieIds);
obj.Results.MainGear.WingBogieNWheels = WingBogieNWheels(bogieIds);
obj.Results.MainGear.WingBogieNRows = NRows(WingBogieType(bogieIds));
obj.Results.MainGear.WingBogieNWheelsPerRow = NWheelsPerRow(WingBogieType(bogieIds));
obj.Results.MainGear.WingBogieSStrutCylCxx = WingBogieSStrutCylCxx;
obj.Results.MainGear.WingBogieSStrutSparCxx = WingBogieSStrutSparCxx;
obj.Results.MainGear.WingBogieDStrutSparCxx = WingBogieDStrutSparCxx;
obj.Results.MainGear.WingBogieRetractionAngle = MainGearRetractionAngle(bogieIds,1,1);

obj.MainGearPosition = MainGearPosition;
obj.NoseGearPosition = NoseGearPosition;

if NGearGroups == 2
  obj.Results.MainGear.FuseBogiePositionRight = MainGearPosition(3,:);
  obj.Results.MainGear.FuseBogieLength = FuseBogieLength;
  obj.Results.MainGear.FuseBogiePcntLoad = PcntOnMainGears(bogieIds,2);
  obj.Results.MainGear.FuseBogieTyreTrack = bogie_tt_tot(bogieIds,2);
  obj.Results.MainGear.FuseBogieWheelBase = bogie_wb_tot(bogieIds,2);
  obj.Results.MainGear.FuseBogieType = FuseBogieType(bogieIds);
  obj.Results.MainGear.FuseBogieNWheels = FuseBogieNWheels(bogieIds);
  obj.Results.MainGear.FuseBogieNRows = NRows(FuseBogieType(bogieIds));
  obj.Results.MainGear.FuseBogieNWheelsPerRow = NWheelsPerRow(FuseBogieType(bogieIds));
  obj.Results.MainGear.FuseBogieSStrutCylCxx = FuseBogieSStrutCylCxx;
  obj.Results.MainGear.FuseBogieSStrutSparCxx = FuseBogieSStrutSparCxx;
  obj.Results.MainGear.FuseBogieDStrutSparCxx = FuseBogieDStrutSparCxx;
  obj.Results.MainGear.FuseBogieRetractionAngle = MainGearRetractionAngle(bogieIds,2,2);
end

% nose gear tyre selection
NoseGearLoad =  MRM * obj.Results.NoseGear.LoadMaxBraking * 1.07; % [kg], safety factors source Currey
NoseTyreLoad = NoseGearLoad / NoseGearNWheels;
% select the tyre with almost the same rated load (25% higher to allow
% aircraft growth without changing tyres)
% tyre index is the row number + 1 in the tyres.csv data file
[~, NoseTyreId] = min( abs(TyresData(:, 3) - (NoseTyreLoad*TyreLoadSF * xpound)) );
NosetyreWeight = TyresData(NoseTyreId, 6) / xpound; % [m]
NosetyreRatedLoad = TyresData(NoseTyreId, 3); % [lbs]
NosetyreDiameter = TyresData(NoseTyreId, 7) / xinch; % [m]
NosetyreWidth = TyresData(NoseTyreId, 8) / xinch; % [m]
NosetyrePressure = psi2pa(TyresData(NoseTyreId, 4)) / 1000; % [kPa]
Nosetyre = TyresTxt(NoseTyreId+1, 1);
% source: Torenbeek 10.5.2, p. 361
NosetyreLatClearance =  (0.23 + 0.0204 * 1.04 * NosetyreWidth * xinch) / xinch;
NoseGearTrack = 2 * StrutCylinderRadius + 2 * NosetyreLatClearance + NosetyreWidth;
xfuseBottomCurve = fusePart.Surface.OML.X(end,:);
zfuseBottomCurve = fusePart.Surface.OML.Z(end,:);
NoseFwdIndex = find( xfuseBottomCurve > NoseGearPosition(1)-NoseGearLength, 1, 'first' );

RetractionAngle = 90 + atand((zfuseBottomCurve(NoseFwdIndex) - (NoseGearPosition(3)+NoseGearLength)) / NoseGearLength) ...
  + atand(NosetyreDiameter/NoseGearLength);

obj.Results.NoseGear.Position = NoseGearPosition;
obj.Results.NoseGear.Length = NoseGearLength;
obj.Results.NoseGear.Type = 2;
obj.Results.NoseGear.TyreTrack = NoseGearTrack;
obj.Results.NoseGear.WheelBase = 0;
obj.Results.NoseGear.NWheels = NoseGearNWheels;
obj.Results.NoseGear.NRows = 1;
obj.Results.NoseGear.NWheelsPerRow = 2;
obj.Results.NoseGear.SStrutCylCxx = NoseBogieSStrutCylCxx;
obj.Results.NoseGear.SStrutSparCxx = NoseBogieSStrutSparCxx;
obj.Results.NoseGear.DStrutSparCxx = NoseBogieDStrutSparCxx;
obj.Results.NoseGear.RetractionAngle = RetractionAngle;
obj.Results.NoseGear.TyreId = NoseTyreId;
obj.Results.NoseGear.TyreWeight = NosetyreWeight;
obj.Results.NoseGear.TyreDiameter = NosetyreDiameter;
obj.Results.NoseGear.TyreRatedLoad = NosetyreRatedLoad / xpound;
obj.Results.NoseGear.TyreWidth = NosetyreWidth;
obj.Results.NoseGear.TyrePressure = NosetyrePressure;
obj.Results.NoseGear.Tyre = Nosetyre;

if isempty(bogieIds) && obj.displayWarnings
  obj.showMessage('No feasible bogies found');
end


obj.Results.MainGear.TyreId = TyreId(bogieIds);
obj.Results.MainGear.TyreWeight = tyreWeight(bogieIds) / xpound; % [kg]
obj.Results.MainGear.TyreDiameter = tyreDiameter(bogieIds); % [m]
obj.Results.MainGear.TyreStaticDiameter = tyreStaticDiameter(bogieIds); % [m]
obj.Results.MainGear.TyreWidth = tyreWidth(bogieIds); % [m]
obj.Results.MainGear.TyreRatedLoad = tyreRatedLoad(bogieIds) / xpound; % [kg]
obj.Results.MainGear.TyrePressure = tyrePressure(bogieIds); % [kPa]
obj.Results.MainGear.Tyre = tyre(bogieIds);

% Remove existing landing gear
partNames = fieldnames(obj.Aircraft.Parts);
gearParts = partNames(cellfun(@(P) isa(obj.Aircraft.Parts.(P),'LandingGear'), partNames));
for i = 1:length(gearParts)
  obj.Aircraft.Parts = rmfield(obj.Aircraft.Parts,gearParts{i});
end


% -- add LandingGear parts --
i = MinNWheelsSolution;
MainGearPart = LandingGear.empty(TotalNStruts,0);

for k = 1 : TotalNStruts
  Name = ['Main Gear ' num2str(k)];
  MainGearPart(k) = LandingGear(Name, obj.Controller);
  MainGearPart(k).Type = 'MainGear';
  MainGearPart(k).ExtPosition = MainGearPosition(k,:);
  MainGearPart(k).TyreDiameter = tyreDiameter(MinNWheelsSolution);
  MainGearPart(k).TyreThickness = tyreWidth(MinNWheelsSolution);
  BogieGroup = round(k/2);
  
  if k == 1 && PlotRetractedGear || k == 3 && PlotRetractedGear
    % show retracted right gears
    MainGearPart(k).Position = BogieStowedPosition(MinNWheelsSolution,:,BogieGroup);
    MainGearPart(k).Orientation = -MainGearStowedOrientation(MinNWheelsSolution,:,BogieGroup);
  else  % show extended gear
    MainGearPart(k).Position = MainGearPosition(k,:);
  end
  
  if k > 2
    % fuselage bogie
    BogieType = ceil(i / numel(WheelsPerStrut));
    MainGearPart(k).Length = FuseBogieLength;
    MainGearPart(k).Location = fusePart.Name;
  else
    % wing bogie
    BogieType = i - ( ceil(i / numel(WheelsPerStrut)) - 1) * numel(WheelsPerStrut);
    MainGearPart(k).Length = MainGearLength;
    MainGearPart(k).Location = mainWing.Name;
  end
  
  MainGearPart(k).NRows = NRows(BogieType);
  MainGearPart(k).NWheelsPerRow = NWheelsPerRow(BogieType);

  if NRows(BogieType) == 1
    XPositions = zeros(1, NWheelsPerRow(BogieType));
  else
    ColXPositions = (0:(NRows(BogieType)-1))' .* (bogie_wb_tot(i,BogieGroup) / (NRows(BogieType) - 1));
    XPositions = repmat(ColXPositions, 1, NWheelsPerRow(BogieType));
  end
  MainGearPart(k).XPositions = XPositions - mean(XPositions(:,1));
  RowYPositions = (0:(NWheelsPerRow(BogieType)-1)) .* (bogie_tt_tot(i,BogieGroup) / (NWheelsPerRow(BogieType) - 1));
  if BogieType == 1 && isnan(RowYPositions), RowYPositions = 0; end
  YPositions = repmat(RowYPositions, NRows(BogieType), 1);
  MainGearPart(k).YPositions = YPositions - mean(YPositions(1,:));

  obj.Aircraft.addPart(MainGearPart(k));

end

% nose gear part

NoseGearPart = LandingGear('Nose Gear', obj.Controller);
NoseGearPart.Type = 'NoseGear';
NoseGearPart.Position = NoseGearPosition;
NoseGearPart.Length = NoseGearLength;
NoseGearPart.Location = fusePart.Name;
NoseGearPart.NRows = 1;
NoseGearPart.NWheelsPerRow = NoseGearNWheels;
NoseGearPart.TyreDiameter = NosetyreDiameter;
NoseGearPart.TyreThickness = NosetyreWidth;
NoseGearPart.XPositions = [0 0];
NoseGearPart.YPositions = [-NoseGearTrack/2 NoseGearTrack/2];


obj.Aircraft.addPart(NoseGearPart);

% -- end add LandingGear parts --


%   % for error checking
%   if isempty(bogieIds)
%     bogieIds = NumBogieTypes;
%   end

% if XMLinput.NumStruts < 3
%   FeasibleTyres = TyreId(bogieIds);
% else
FeasibleTyres = TyreId .* ~infeasible;
% end


% if no result give error messages
% for i = bogieIds
%   if infeasible(i,7) == 1
%     obj.showMessage('Aircraft tyre loading too high');
%   elseif (infeasible(i,7) == 2) || (infeasible(i,7) == 6)
%     obj.showMessage('Aircraft is not able to operate on selected minimum flexible surface airport');
%   elseif (infeasible(i,7) == 4) || (infeasible(i,7) == 6)
%     obj.showMessage('Aircraft is not able to operate on selected minimum rigid surface airport');
%   end
% end



% brake sizing source Currey p. 140
% CS 25.735

NBrakedWheels = TotalNWheelsFeasible(bogieIds); % all wheels MLG

resultsmat = zeros(length(bogieIds),1);
brakeWeight = resultsmat;
brakeVolume = resultsmat;
heatsinkId = resultsmat;
heatsinkInnerDiameter = resultsmat;
heatsinkOuterDiameter = resultsmat;
heatsinkVolperWidth = resultsmat;
heatsinkWidth = resultsmat;
brakeWidth = resultsmat;
wheelWidth = resultsmat;
wheelWeightFactor = resultsmat;
rimWeight = resultsmat;

% brake weight vs kinetic energy fig 7.5 p. 141
%            W [lbs] RTO 5stop 100stop 250 stop [lb * ft *10^6]
% brake_WvsKE = [20   4.3   3.8   1.5   1.0
%                40   7.6   4.9   2.8   1.9
%                80   14.3  9.3   5.4   3.8
%                120  22.3  14.7  8.4   6.1
%                160  30.8  20.4  11.6  8.7
%                200  39.4  26.2  14.9  11.3
%                240  48.1  31.9  20.4  16.1
%                280  59.0  39.8  24.0  19.0
%                320  68.4  46.1  27.7  21.9
%                360  77    52.6  31.4  24.9
%                400  87    59.5  35.3  27.8];

StallSpeedTakeoff = sqrt( MRM * ATM.Gravity * 2 / (obj.Aircraft.Reference.Area * ATM.Density * obj.Aircraft.PerformanceParameters.CLmaxTakeOff) ); % [m/s]
StallSpeedLanding = sqrt( LandingM * ATM.Gravity * 2 / (obj.Aircraft.Reference.Area * ATM.Density * obj.Aircraft.PerformanceParameters.CLmaxLanding) ); % [m/s]

Vpoweroffstall_to = 1.2 * m2ft(StallSpeedTakeoff); % [ft/s]
Vpoweroffstall_landing =  1.2 * m2ft(StallSpeedLanding); % [ft/s]

for i = 1:length(bogieIds)
  % 1 stop rejected take-off at MTOM stop with 6 ft/s^2 deceleration
  % KE = 0.5 * M * V^2 [lbf * ft]
  KEto = 0.5 * MRM * xpound  * xpoundf / NBrakedWheels(i) * Vpoweroffstall_to ^ 2 / 10^6; % [ lbf * ft 10^6]
  % equation derived from Currey fig 7.5
  brakeRTOweight = -9.9e-3 * KEto^2 + 5.4115 * KEto + 9.974e-1; % [lbs]
  
  % 5 stops at maximum landing weight with 10 ft/s^2 deceleration
  KEmaxlanding = 0.5 * LandingM * xpound  * xpoundf / NBrakedWheels(i) * Vpoweroffstall_landing ^ 2 / 10^6;
  brake5StopsWeight = -2.99e-2 * KEmaxlanding^2 + 8.4625 * KEmaxlanding - 2.1037; % [lbs]
  
  % 250 stops at design landing weight with 10 ft/s^2 deceleration
  KElanding = 0.5 * DesignLandingM * xpound  * xpoundf / NBrakedWheels(i) * Vpoweroffstall_landing ^ 2 / 10^6;
  brake250StopsWeight = -1.119e-1 * KElanding^2 + 16.6828 * KElanding + 13.6904; % [lbs]

  brakeWeight(i) = mean([brakeRTOweight brake5StopsWeight brake250StopsWeight]);
  brakeVolume(i) = 3.3 * brakeWeight(i) - 84.2; % [in3]

  % scale brakes if heatsink material is carbon
  if strcmpi(HeatsinkMaterial, 'Carbon')
    brakeWeight(i) = brakeWeight(i) * 0.4; % [lbs]
    brakeVolume(i) = brakeVolume(i) * 1.28; % [in3]
  end

  % --- heatsink sizing ---

  
  if (rimDiameter(bogieIds(i)) < 8) && obj.displayWarnings
    obj.showMessage('small wheels not supported for brake sizing');
  end

  heatsinkDims = [8   4.75    7.25    23.8
                  9   5.1     8       29.25
                  10  5.501   8.625   34.7
                  11  5.9     9.375   40
                  12  6.25    10      47.9
                  13  6.8     11      59
                  14  7.376   12      70.4
                  15  8.126   13      80.9
                  16  8.75    13.75   88.4
                  17  9.5     14.75   100.0
                  18  10.126  15.75   114.3
                  19  10.75   16.5    123.1
                  20  11.5    17.5    136.7
                  21  12.25   18.5    150.9
                  22  12.876  19.5    168.5
                  23  13.751  20.375  176.3
                  24  14.375  21.375  195.2
                  25  15.125  22.375  212.1];

  % C = polyfit(heatsinkDIms(:,1),heatsinkDIms(:,4),2);
  % heatsinkVolperWidth = polyval(C,rimDiameter) % [lbs]
  heatsinkId(i) = find( heatsinkDims(:,1) == round(rimDiameter(bogieIds(i))), 1 );
  heatsinkInnerDiameter(i) = heatsinkDims(heatsinkId(i), 2);
  heatsinkOuterDiameter(i) = heatsinkDims(heatsinkId(i), 3);
  heatsinkVolperWidth(i) = heatsinkDims(heatsinkId(i), 4);
  heatsinkWidth(i) = brakeVolume(i) / heatsinkVolperWidth(i);
  brakeWidth(i) = heatsinkWidth(i) + 2; % including actuator
  wheelWidth(i) = WheelsData(FeasibleTyres(bogieIds(i)), 1);

  if heatsinkWidth(i) > wheelWidth(i)
    % assuming the space available in the wheel is about the width between
    % the wheel flanges
%     obj.showMessage('heatsink width required is too large for rim size');
  end

  % wheelFactorWeight = [100    12
  %                      200    21
  %                      300    29
  %                      400    37
  %                      500    45
  %                      600    52
  %                      800    66
  %                      1000   80
  %                      2000   140
  %                      3000   205
  %                      4000   260
  %                      5000   310
  %                      6000   355
  %                      8000   460
  %                      10000  550];
  wheelWeightFactor(i) = (tyreRatedLoad(bogieIds(i)) * (tyreDiameter(bogieIds(i)) * xinch)) / 1000;
  % assuming forged aluminium wheel, source Currey p. 145, fig 7.11
  rimWeight(i) = 0.2511 * wheelWeightFactor(i)^0.8354; % [lbs] excl. heat sink
end

NosewheelWeightFactor = (NosetyreRatedLoad * (NosetyreDiameter * xinch)) / 1000;
NoserimWeight = 0.2511 * NosewheelWeightFactor^0.8354; % [lbs]
obj.Results.NoseGear.RimWeight = NoserimWeight / xpound; % [kg]
obj.Results.NoseGear.RimDiameter = WheelsData(NoseTyreId, 2) / xinch; % [m]
obj.Results.NoseGear.RimFlangeHeight = WheelsData(NoseTyreId, 3) / xinch; % [m]
obj.Results.NoseGear.RimWidth = WheelsData(NoseTyreId, 1) / xinch; % [m]

obj.Results.MainGear.RimDiameter = rimDiameter(bogieIds) / xinch; % [m]
obj.Results.MainGear.RimFlangeHeight = rimFlangeHeight(bogieIds) / xinch; % [m]
obj.Results.MainGear.RimWidth = rimWidth(bogieIds) / xinch; % [m]
obj.Results.MainGear.RimWeight = rimWeight / xpound; % [kg]
obj.Results.MainGear.BrakeWeight = brakeWeight / xpound; % [kg]
obj.Results.MainGear.BrakeVolume = brakeVolume / xinch^3; % [m3]


% --- MLG Shock absorber design ---

% stroke length, source Currey p. 83
SinkSpeed = 10; % [ft/s]
LandingLoadFactor = 1.2; % range 0.7 - 1.5
TyreEfficiency = 0.472;
TyreDeflection = (tyreDiameter(bogieIds(1)) - tyreStaticDiameter(bogieIds(1))) / 2 * xinch / 12; % [ft] 4 / 12
ShockEfficiency = 0.9; % range 0.8 - 0.9
% ft^2 / s^2 / { ft/ s^2 } = ft
ShockStroke = ft2in((SinkSpeed^2 / (2 * m2ft(ATM.Gravity)) / LandingLoadFactor - TyreDeflection * TyreEfficiency) / ShockEfficiency); % [in]

ShockStroke = ShockStroke + 1; % 1 inch extra stroke safety factor [in]

% source Currey p. 97
CompressionRatio_StaticExtended = 4/1; % 4/1 typical for transports
CompressionRatio_CompressedStatic = 3/1; % 3/1 typical for transports
StrutStaticLoad = F_m_CGaft * MRM / NStruts(end) * xpound; % static load on ground [lbs]
NoseStrutStaticLoad = F_n_CGfwd * MRM * xpound; % static load on ground [lbs]
StrutExtendedLoad = StrutStaticLoad / CompressionRatio_StaticExtended;
StrutCompressedLoad = StrutStaticLoad * CompressionRatio_CompressedStatic;
StrutP2 = 1500; % assumed static pressure source Currey p.99 [psi]
StrutP1 = StrutP2 / CompressionRatio_StaticExtended; % extended pressure
StrokeRatio = 0.16;
StrutStaticPressure = 1500; % [psi]
StrutPistonArea = StrutStaticLoad / StrutStaticPressure; % [in^2]
NoseStrutPistonArea = NoseStrutStaticLoad / StrutStaticPressure; % [in^2]
StrutD = ShockStroke * StrutPistonArea; % strut displacement volume
StrutV3 = 0.1 * StrutD; % compressed volume, source Currey p. 98
StrutV1 = StrutV3 + StrutD; % extended
StrutV2 = StrutP1 * StrutV1 / StrutP2; % static

% V1 - Vx = stroke*area
% Vx = V1 - stroke*area
% Px = P1*V1 / Vx

StrutStaticStroke = -( StrutP1 * StrutV1 / StrutP2 - StrutV1 ) / StrutPistonArea;
StrutStrokes = 0 : StrutStaticStroke/5 : StrutStaticStroke;
StrutStrokes(6:11) = StrutStaticStroke : (ShockStroke - StrutStaticStroke) / 5 : ShockStroke;
StrutVx = StrutV1 - StrutStrokes * StrutPistonArea;
StrutP = StrutP1 * StrutV1 ./ StrutVx(1:5); % isothermal compression pressure

polyN = 1.35; % 1.35 for separated oil and gas, 1.1 otherwise
StrutP(6:11) = StrutP2 * ( StrutV2 ./ StrutVx(6:11) ) .^ polyN; % polytropic compression

if StrutP(1) < 60 && obj.displayWarnings
  % if pressure lower than 60 psi sticking due to friction
  obj.showMessage('shock absorber pressure too low');
end
if StrutP(end) > 6000 && obj.displayWarnings
  % if pressure higher than 6000 psi seal leakage occurs
  obj.showMessage('shock absorber pressure too high');
end

StrutF = StrutP .* StrutPistonArea; % [lbs]
obj.Results.MainGear.StrutStaticLoad = StrutStaticLoad / xpound; % [kg]
StrutCompressedG = StrutF(end) / StrutStaticLoad; % G force when fully compressed
obj.Results.MainGear.StrutCompressedG = StrutF(end) / StrutStaticLoad; % G force when fully compressed
obj.Results.MainGear.LandingLoadFactor = LandingLoadFactor;

% shock absorber orifice area restricting hydraulic fluid flow [m2]
% source: Currey p. 119
PistonOrificeA = 0.3 * (StrutPistonArea) / StrutCompressedG ...
  * sqrt(StrutPistonArea * ShockStroke / (StrutStaticLoad)) / xinch^2;


% A = pi * r^2, r = sqrt(A/pi)
% required piston overlap, source Currey p. 111
MinPistonLength = ShockStroke + 2.75 * 2 * sqrt(StrutPistonArea / pi);


obj.Results.MainGear.MinPistonLength = MinPistonLength / xinch; % [m]
obj.Results.MainGear.StrutPistonArea = StrutPistonArea / xinch^2; % [m2]
obj.Results.NoseGear.StrutPistonArea = NoseStrutPistonArea / xinch^2; % [m2]
obj.Results.MainGear.ShockStroke = ShockStroke / xinch; % [m]
obj.Results.MainGear.ShockEfficiency = ShockEfficiency;
obj.Results.MainGear.ShockStaticStroke = StrutStaticStroke / xinch; % [m]
obj.Results.MainGear.polyN = polyN;
obj.Results.MainGear.StrutP1 = psi2pa(StrutP1) / 10^6; % [MPa]
obj.Results.MainGear.StrutP2 = psi2pa(StrutP2) / 10^6; % [MPa]
obj.Results.MainGear.StrutV1 = StrutV1 / xinch^3; % [m3]
obj.Results.MainGear.StrutV2 = StrutV2 / xinch^3; % [m3]
obj.Results.MainGear.StrutV3 = StrutV3 / xinch^3; % [m3]
obj.Results.MainGear.PistonOrificeA  = PistonOrificeA;


% -- debug results and figures

if obj.debug
  
  
  % bogie
  obj.Results.MainGear.FeasibleTyres = FeasibleTyres;
  obj.Results.MainGear.FeasibleWheels = FeasibleTyres;


  obj.Results.MainGear.ACNsFlex = ACNsFlex;
  obj.Results.MainGear.ACNsRigid = ACNsRigid;
  obj.Results.MainGear.PcntOnMainGears = PcntOnMainGears;
  
  obj.Results.MainGear.xMainGearStowageFwd = xMainGearStowageFwd;
  obj.Results.MainGear.xMainGearStowageAft = xMainGearStowageAft;
  obj.Results.MainGear.zMainGearStowageTop = zMainGearStowageTop;
  obj.Results.MainGear.zMainGearStowageBottom = zMainGearStowageBottom;
  obj.Results.MainGear.MainGearStowageWidth = MainGearStowageWidth;
  obj.Results.NoseGear.xNoseGearStowageFwd = xNoseGearStowageFwd;
  obj.Results.NoseGear.xNoseGearStowageAft = xNoseGearStowageAft;
  obj.Results.MainGear.BogieBoundBoxStowedMax = BogieBoundBoxStowedMax;
  obj.Results.MainGear.BogieBoundBoxStowedMin = BogieBoundBoxStowedMin;
  
  obj.Results.StallSpeedTakeoff = StallSpeedTakeoff;
  obj.Results.StallSpeedLanding = StallSpeedLanding;
  
  % --- bogie infeasibility plot ---

  obj.Controller.getFigure(123);
  plot(1:NBogieTypes,infeasible)

  obj.Controller.getFigure(124);
  plot(StrutStrokes,StrutF)
end


% if plotFigures
%   obj.Controller.getFigure(125);
%   mesh([ Position_MLG(1) Position_MLG(1)], ...
%     [Position_MLG(2) Position_MLG(2)], ...
%     [zRef-h_g zRef-h_g; Position_MLG(3) Position_MLG(3)], ...
%     'LineWidth',3)
% 
%   hold on
% 
%   mesh([ Position_MLG(1) Position_MLG(1)], ...
%     [-Position_MLG(2) -Position_MLG(2)], ...
%     [zRef-h_g zRef-h_g; Position_MLG(3) Position_MLG(3)], ...
%     'LineWidth',3)
% 
%   mesh([ Position_NLG(1) Position_NLG(1)], ...
%     [-Position_NLG(2) -Position_NLG(2)], ...
%     [zRef-h_g zRef-h_g; Position_NLG(3) Position_NLG(3)], ...
%     'LineWidth',3)
% end

end

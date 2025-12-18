function [c, ceq] = VTnonlincon(obj,x,Inputs)
% Constraints for the optimization
%
% Most of the calculations in this file are based on equations and graphs
% in 'Static Directional Stability and Control of Transport Aircraft' by E.
% Obert. References to I-# refer to a specific page in the appendices of this
% report. 
% Whenever there is a reference to Raymer the book that is refered to is
% 'Aircraft Design: A Conceptual Approach' by D.P. Raymer.

%% Hardcoded values

aileronDeflection = 25; % degrees
EngineLengthFudging = 1.5; % Increase in engine length

%% Constants

sideslip = 11.5; % degrees (equivalent to 20% sideslip during crosswind landing, as asind(0.2) = 11.5)

%% Settings

% Initiator
fuselage = obj.Aircraft.findPart('Fuselage');
engine = obj.Aircraft.findPart('Engine');
Type        = engine{1}.Type;

wing = obj.Aircraft.findPart('MainWing');
verticalTail = obj.Aircraft.findPart('VerticalTail');
horizontalTail = obj.Aircraft.findPart('HorizontalTail');
performance = obj.Aircraft.PerformanceParameters;
seaATM  = Atmosphere(0);
cruiseATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
weights = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
HTdata = obj.Controller.getModuleResults('HorizontalStabilityEstimation');

% Settings
minSideslip = obj.Controller.getSetting('minimumSideslip');
rudderDeflectionGoal = obj.Controller.getSetting('maximumRudderDeflection');
rudderChordCoeff = obj.Controller.getSetting('rudderChordCoeff');
rudderSpanCoeff = obj.Controller.getSetting('rudderSpanCoeff'); 
rudderHeightCoeff = obj.Controller.getSetting('rudderHeightCoeff');
flapSpanCoeff = obj.Controller.getSetting('flapSpanCoeff');
aileronSpanCoeff = obj.Controller.getSetting('aileronSpanCoeff');
aileronChordCoeff = obj.Controller.getSetting('aileronChordCoeff');
aileronYpositionCoeff = obj.Controller.getSetting('aileronYpositionCoeff');
flapAngleTakeOff = obj.Controller.getSetting('flapAngleTakeOff');
slatAngleTakeOff = obj.Controller.getSetting('slatAngleTakeOff');
AoATakeOff = obj.Controller.getSetting('AoATakeOff');
flapAngleCruise = obj.Controller.getSetting('flapAngleCruise');
slatAngleCruise = obj.Controller.getSetting('slatAngleCruise');
AoACruise = obj.Controller.getSetting('AoACruise');
flapAngleLanding = obj.Controller.getSetting('flapAngleLanding');
slatAngleLanding = obj.Controller.getSetting('slatAngleLanding');
AoALanding = obj.Controller.getSetting('AoALanding');

if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
    tailType = lower(obj.Aircraft.ConfigurationParameters.TailType);
else
    tailType = 'standard';
end


%% Get Vertical tail planform
X = x.*Inputs.xNorm;
VT = obj.VTplanform(X,Inputs);

%% Goal values for static lateral-directional stability for cruise %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Calculation of the yawing and rolling-moment derivatives with respect to
% sideslip during cruise, and the goal values for these derivatives as
% defined in Raymer.

% Flight phase dependent parameters
rudderAngle = 0;
flapAngle = flapAngleCruise;
slatAngle = slatAngleCruise;
AoA = AoACruise;
ATM = cruiseATM;
weight = weights.HarmonicMission.MTOM*ATM.Gravity;  % Aircraft weight [N]
CGposition = weights.TotalCGHarmonic;               % Position of the center of gravity

%% Wing, flap, and aileron related parameters
wingArea = obj.Aircraft.Reference.Area;     % wing area, S_W
wingDihedral = mean(wing.Dihedrals);        % wing dihedral, Gamma
wingAR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
wingTaper = prod(wing.Tapers);
wingSweepQC = mean(wing.Sweeps(0.25));        % wing quarter chord sweep angle, Lambda
wingChord = wing.meanAeroChord;             % wing mean aerodynamic chord
wingRootChord = wing.RootChord;             % wing root chord
wingTipChord = wingRootChord*wingTaper;     % wing tip chord
wingTcRatio = mean(wing.TcRatios);          % wing thickness-to-chord ratio 
flapSpan = flapSpanCoeff*wing.Span;          % wing spanlength that is covered by flaps
aileronChord = aileronChordCoeff*wingChord; % aileron chord length

%% Body or fuselage related parameters

% Lengths
maxBodyHeightAtWing = fuselage.Height;                      % Maximum body height at the wing-body intersection, d
maxBodyWidth = fuselage.Diameter;                           % Maximum body width, w

% Determination of the fuselage height at the vertical tail and of the
% vertical tail span as defined in Obert I-19
xCA = fuselage.CenterAirfoil(:,1);
uCA = fuselage.CenterAirfoil(:,2);
lCA = fuselage.CenterAirfoil(:,3);
hCA = fuselage.CenterAirfoil(:,4);
fuselageHeightAtVT = interp1(xCA,hCA,VT.MAC_QCposition(1),'linear',0); % D_V, definition on I-19
fuselageTopatVT = interp1(xCA,uCA,VT.Position(1)-VT.RootChord/2); % At mid-chord (Position = Trailing edge!)
zCenterLine = mean((uCA+lCA)/2); % Approximate center line of fuselage

% Calculation for the body height at quarter and three quarter fuselage length
q1 = find(fuselage.CenterAirfoil(:,1)>=fuselage.Length*0.25,1,'first');
q3 = find(fuselage.CenterAirfoil(:,1)>=fuselage.Length*0.75,1,'first');
bodyHeightAtQuarterLength = fuselage.CenterAirfoil(q1,4);
bodyHeightAtThreeQuarterLength = fuselage.CenterAirfoil(q3,4);

% Areas
maxFuselageDiameter = fuselage.Height;                    % Maximum (vertical) diameter of the fuselage cross-section, D_f_max
maxFuselageCrossSection = pi*(0.5*fuselage.Diameter)^2;     % Maximum cross-section of the fuselage, S_fus.cross
bodySideArea = fuselage.planform(2);                        % Body side area, S_B_s

%% Rudder tail parameters

% Exposed parameters
coveredSpan = fuselageTopatVT-VT.Position(3); % Positive if position is lower than fuselage top
exposedSpan = VT.Span-coveredSpan;
exposedRootChord = VT.RootChord-coveredSpan*(VT.RootChord-VT.TipChord)/VT.Span;

% Rudder related parameters
rudderChord = rudderChordCoeff*VT.MAC;             % Rudder chord length
rudderSpan = rudderSpanCoeff*exposedSpan;         % Rudder span length
rudderHeight = rudderHeightCoeff*exposedSpan;     % Vertical distance from vertical tail root chord to rudder root
rudderRootChord = exposedRootChord-((exposedRootChord-VT.TipChord)/exposedSpan)*rudderHeight;  % Vertical tail chord at the root of the rudder
rudderTipChord = exposedRootChord-((exposedRootChord-VT.TipChord)/exposedSpan) ...
    *(rudderHeight+rudderSpan);                                 % Vertical tail chord at the tip of the rudder
SVR = rudderSpan*(rudderRootChord+rudderTipChord)/2;                % Part of vertical tailplane affected by the rudder, S_V_R on I-19


%% Horizontal tail parameters
HTarea = horizontalTail.Area;
HTspan = horizontalTail.Span;
HTtaper = prod(horizontalTail.Tapers);
HTsweep = mean(horizontalTail.Sweeps(0.25));
HTAR = HTspan^2/HTarea;
HTdihedral = mean(horizontalTail.Dihedrals);
if strcmpi(tailType,'ttail')
    HTzPos = VT.Outline(4,2); % LE tip, z coordinate
elseif strcmpi(tailType,'cruciform')
    HTzPos = VT.Span*obj.Controller.getSetting('HTailVTailFraction') + VT.Position(3);
    % slightly offset from true Initiator planform definition
else
    HTzPos = horizontalTail.Position(3);
end

if(exist('HTdata.ZeroLiftAoA','var')==1)
    AoAHTZeroLift = HTdata.ZeroLiftAoA;
else
    AoAHTZeroLift = 1.5;                    % alpha*_h, Horizontal tailplane zero-lift angle-of-attack relative to tailplane reference plane, value from Obert II
end
if(exist('HTdata.downwash.cruise','var')==1)
    HTdownwash = HTdata.downwash.cruise;     % Downwash at the horizontal tail during cruise, from the StabilizingSurfaceSizing module
else
    HTdownwash = 1.7+0.28*AoA;               % Downwash at the horizontal tail, approximation from Obert II
end
AoAHT = AoA + horizontalTail.Twists(1)-HTdownwash;    % Horizontal tailplane angle-of-attack, alpha_h [deg]

%% Engine related parameters
engineLocations = cellfun(@(E) E.Location, engine,'UniformOutput',false);   % Determine the aircraft parts that the engines are attached to
NenginesWing = sum(ismember(engineLocations,'Main Wing'));  % Number of engines on the wing, n_nac
NenginesFuse = sum(ismember(engineLocations,'Fuselage'));   % Number of engines on the fuselage, n_nac
nacellePositionConstantWing = 0.00175;                      % K_nac, value from Obert, constant used in the calculation of the tail-off sideforce
nacellePositionConstantFuse = 0.00025;                      % K_nac, value from Obert, constant used in the calculation of the tail-off sideforce
% Series of operations to make the format of engine parameters usable in
% calculations
    engPos = cellfun(@(E) E.Position', engine,'UniformOutput',false);   % make cell array of engine positions (x,y,z-position data)
    enginePositions = cell2mat(engPos);                                 % convert cell array into a single matrix of engine positions
    engineLengths = cellfun(@(E) E.Length, engine);                     % make array of the engine lengths
zNacelle = mean(enginePositions(3,:))-zCenterLine;                      % mean value of the fuselage engine positions in vertical direction
xExhaust = mean(enginePositions(1,:))+mean(engineLengths)*EngineLengthFudging; % mean value of longitudinal position of exhaust

%% Speeds and velocities
% Cruise speed or cruise Mach number calculation
if isfield(obj.Aircraft.Requirements,'CruiseSpeed')
	cruiseSpeed = obj.Aircraft.Requirements.CruiseSpeed;
elseif isfield(obj.Aircraft.Requirements, 'CruiseMach')
	cruiseMach  = obj.Aircraft.Requirements.CruiseMach;
	cruiseSpeed = cruiseMach * cruiseATM.SpeedOfSound;
else
	error('Please specify CruiseSpeed or Mach')
end
% Other speeds
stallSpeedTakeOff = sqrt((2*weights.HarmonicMission.MTOM*seaATM.Gravity)/...
    (seaATM.Density*performance.CLmaxTakeOff*wingArea));
takeOffSpeed = stallSpeedTakeOff*1.2;
velocity = cruiseSpeed;
Mach = velocity/ATM.SpeedOfSound;

%% Engine thrust rest
%assume max power @take-off, hence take-off speed. T*V=P
if strcmp(Type, 'DuctedFan') || strcmp(Type, 'TurboProp')
    engineThrust = cellfun(@(E) E.Power/takeOffSpeed, engine);                          % creates an array with engine thrust values
    Keod = 1.25; % constant for high bypass ratio jet or variable pitch propeller, AFDAAFC1 page 218
else
    engineThrust = cellfun(@(E) E.Thrust, engine);                          % creates an array with engine thrust values
    if mean(cellfun(@(E) E.BypassRatio, engine)) < 3
        Keod = 1.15; % constant for low bypass ratio jet, AFDAAFC1 page 218
    else
        Keod = 1.25; % constant for high bypass ratio jet or variable pitch propeller, AFDAAFC1 page 218
    end
end



%% Positions and C_L             
xCoG = fuselage.Position(1)+CGposition(1);  % x_m
zHT = HTzPos-VT.Position(3);
hW = wing.Position(3)-zCenterLine; % vertical distance from the wing centerline to the fuselage centerline
zW = -hW; % distance from body centerline to quarter-chord point of exposed wing root chord, positive for the quarter chord point below the body centerline
CL_Wing = weight/(0.5*ATM.Density*velocity^2*wingArea); % Wing lift coefficient: L/q*Sw (start of cruise)

%% Endplate effects
bvdv = VT.Span/fuselageHeightAtVT;

% Influence of fuselage, empirical factor.
load('A_Aref_Endplate.mat') % Data from figure I-39, thesis figure A.15.
KVHb_taper06 = interp1(Span_Height_Ratio,A_Aref06,bvdv,'linear',1.03);
KVHb_taper1 = interp1(Span_Height_Ratio,A_Aref1,bvdv,'linear',1.03);
KVHb = interp1([0.6 1],[KVHb_taper06, KVHb_taper1],VT.Tapers,'linear',KVHb_taper06);

% Empirical endplate factor for the influence of the fuselage, from Datcom 5.3.1.1-22d, thesis figure A.16.
if bvdv <= 2
    KVHk = 0.75;
elseif bvdv < 3.5
    KVHk = 0.75+0.25*(bvdv-2)/1.5;
else
    KVHk = 1;
end

% Empirical endplate factor for presence of the horizontal tail plane
KVHah0 = obj.endPlateHT(HTarea,VT.Area,zHT,VT.Span);

% Empirical endplate factor of the horizontal tail lift on the vertical tailplane
KVH = KVHah0 * (1-0.014*(AoAHT+AoAHTZeroLift));

% Vertical tail aspect ratios for use in equations and figures that use wing aspect ratios
VT.AReff = VT.AR*KVH;
VTA = 2*VT.AReff;

%% Lift curve slope
CLalphaV = obertAppendixI21(VTA,VT.SweepsQC,VT.Tapers);          % Gradient of vertical tailplane lift due to angle-of-attack, alternative notation of C_L_alpha_V is C_F_beta_V

%% Determination of the maximum lift and the angle of attack for maximum lift for the vertical tail

[C1,C2] = datcomFigure413424b(VT.Tapers);
lowARfactor = (C1+1)*VTA*cosd(VT.SweepsLE);
if lowARfactor < 3 % Limit of datcom figure is AR=3
    VTaoaCLmax = datcomFigure413425(C1,C2,VTA,VT.SweepsLE,VT.Tapers,Mach);
else
    % Airfoil Clmax at Mach = 0.2
    M1 = 0.2;
    M2 = M1/cosd(VT.SweepsLE);
    V1 = M2*ATM.SpeedOfSound;
    Rc = (ATM.Density*V1*VT.MAC)/ATM.DynamicViscosity*10^-6;    % Reynolds number
    afClmaxV = obj.airfoilCLmax(verticalTail.Sections(1),Rc,M1);
    CLratio = datcomFigure413421a(Inputs.Sharpness,VT.SweepsLE);
    deltaCL = datcomFigure413422(Inputs.Sharpness,VT.SweepsLE,Mach);
    CLmaxV = afClmaxV*CLratio+deltaCL;
    deltaAlphaCLmax = datcomFigure413421b(Inputs.Sharpness,VT.SweepsLE);
    VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
end

%% Effect of dorsal fin
% Change in lift curve slope of the vertical tail due to a dorsal fin, based on graphs on I-38 (Thesis fig A.17)
% Displacement of the vertical tailplane aerodynamic center due to a dorsal
% fin, based on graphs on I-25 to I-38
AllParts = obj.Aircraft.findPart('AllParts');
for i = 1:length(AllParts)
    if isa(AllParts{i},'DorsalFin')
        dorsalFin = obj.VTdorsal(VT);       % get DorsalFin object and update to current VT planform
        DFarea = dorsalFin.Area;
        KdfXac = -1.724*(DFarea/VT.Area);            % linear relation deduced from I-38 top figure
        VTdeltaXac = KdfXac*VT.MAC;                % forward movent of the aerodynamic center of the vertical tail
        VTaeroCenterPos = [VT.MAC_QCposition(1)+VTdeltaXac, VT.MAC_QCposition(2), VT.MAC_QCposition(3)];
        KdfCL = 0.4286*(DFarea/VT.Area)+1;           % linear relation deduced from I-38 bottom figure
        CLalphaV = KdfCL*CLalphaV;
        if lowARfactor >= 4
            VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
        end
        VTaoaCLmax = VTaoaCLmax + 7;                % based on I-25 to I-34
        break
    else
        VTaeroCenterPos = VT.MAC_QCposition;
    end
end
VTaoaCLmaxG = VTaoaCLmax;
obj.Results.Constraints.VTaoaCLmaxG = VTaoaCLmaxG;

%% Flap deflection coefficients
[DeltaCybetaFL,DeltaCnbetaFL] = obertAppendixI14(rudderAngle,flapAngle);
DeltaClbetaFL = rollingMomentChangeFlapDeflection(AoA,flapAngle,NenginesWing);

%% Tail-off sideforce coefficient due to sideslip
% Or sideforce due to sideslip derivative: C_y_beta
% Interference factor derived from graph on page I-15
% zw/(d/2) is always between -1 and 1 when the wing is attached to the body
% and thus within the limits of the graph on page I-15
if zW/(maxBodyHeightAtWing/2) > 0
    wingBodyInterferenceFactor = 0.49*(zW/(maxBodyHeightAtWing/2))+1;  % K_i 
else
    wingBodyInterferenceFactor = -0.85*(zW/(maxBodyHeightAtWing/2))+1;
end

% Obert equation 1, Thesis equation 3.11
CybetaWFN = -(maxFuselageCrossSection/wingArea)*wingBodyInterferenceFactor*...
    (2*pi/180)-0.0001*wingDihedral+DeltaCybetaFL-0.00175*NenginesWing-0.00025*NenginesFuse;

%% Tail-off yawing moment coefficient due to sideslip
% Interference factor K_N derived from Datcom figure 5.2.3.1-8
% Effect of fuselage Reynolds number on wing-body C_n_beta (K_R_l)
% from Datcom figure 5.2.3.1-9

KN = datcomFigure52318(xCoG,fuselage.Length,...
    bodySideArea,bodyHeightAtQuarterLength,bodyHeightAtThreeQuarterLength,...
    maxFuselageDiameter,maxBodyWidth);

Re = (ATM.Density*velocity*fuselage.Length)/ATM.DynamicViscosity;    % Reynolds number
KRl = 0.2047*log(Re*10^-6)+1;

% thesis figure A.3
CnbetaWFN = -KN*KRl*(bodySideArea/wingArea)*(fuselage.Length/wing.Span)+DeltaCnbetaFL;

%% Tail-off rolling moment coefficient due to sideslip
% Lift dependent rolling moment due to sideslip, in radians
ystar = (VT.MAC_position(3)-VT.Position(3)) / VT.Span;
ClbetaOverCLW = -0.5*((3/(wingAR*(1+wingTaper)))+ystar*(tand(wingSweepQC)...
    -(6/wingAR)*((1-wingTaper)/(1+wingTaper))))+0.05;

% Dihedral effect of the wing on the tail-off rolling moment due to
% sideslip
ClbetaOverGamma = obertAppendixI52(wingAR,wingSweepQC,wingTaper); % C_l_beta/dihedral
ClbetaGamma = ClbetaOverGamma*wingDihedral - 0.0005*wingDihedral...
    *sqrt(wingAR)*(maxFuselageDiameter/wing.Span)^2; % C_l_beta_dihedral, from Obert I-110

% Thesis equation 3.12
ClbetaWFN = ClbetaOverCLW*(CL_Wing/(180/pi)) + ClbetaOverGamma*wingDihedral...
    - (0.042*(zW/maxFuselageDiameter)+0.0005*wingDihedral)*sqrt(wingAR)* ...
    (maxFuselageDiameter/wing.Span)^2+DeltaClbetaFL;

% Alternate method for determining ClbetaWFN:
% ClbetaCLsweep = RoskamVIfigure1020(wingSweep,wingTaper,wingAR);
% KMsweep = RoskamVIfigure1021(wingSweep,wingAR,Mach);
% lfLE = getPosOnLeadingEdge(wing,1);
% lfTE = getPosOnTrailingEdge(wing,1);
% lf = lfTE(1)-lfLE(1);
% Kf = RoskamVIfigure1022(wingSweep,wingAR,wing.Span,lf);
% ClbetaCLar = RoskamVIfigure1023(wingTaper,wingAR);
% ClbetaDihedral = RoskamVIfigure1024(wingTaper,wingAR,wingSweep);
% dfave = (maxFuselageCrossSection/0.7854)^0.5;
% DeltaClbetaDihedral = -0.0005*wingAR*(dfave/wing.Span)^2;
% KMdihedral = RoskamVIfigure1025(wingAR,wingSweep,Mach);
% DeltaClbetaZ = 0.042*wingAR^0.5 * (zW/wing.Span)*(dfave/wing.Span);
% ClbetaTwist = RoskamVIfigure1026(wingAR,wingTaper);
% 
% ClbetaWFN2 = (180/pi)*(CLW*(ClbetaCLsweep*KMsweep*Kf + ClbetaCLar) + ...
%     wingDihedral *(ClbetaDihedral*KMdihedral + DeltaClbetaDihedral) ...
%     + DeltaClbetaZ + ClbetaTwist*(wingTwist*tand(wingSweep)) );

%% Sidewash

% Dynamic pressure ratio times lift carry-over factor for the vertical
% tailplane on the fuselage, with no dorsal fin
qVqKFV = obertAppendixI71(flapAngle,slatAngle,AoA,NenginesFuse);

% Sidewash or cross-flow due to the presence of the fuselage
% Graph on Obert page I-46
% Fuselage-fin interference factor = sidewashFuselage = (1+partialDeriv(sigma/beta))*(q_v/q)*K_VH
bvdv = VT.Span/fuselageHeightAtVT;
load('FuseFinIntSideslip.mat');
FFsideslip = FuseFinSideslip;
sidewashFuselage = interp1(bvdv_figure,FFsideslip,bvdv,'linear',FFsideslip(end));

% Sidewash due to wing-fuselage interference (equation 8 Obert)
% delta of dsigma_dbeta*(q_v/q)*K_FV
sidewashWingFuseInterference = -0.4*(hW/maxFuselageDiameter);

% Sidewash due to wing dihedral and sweep (equation 9 Obert)
% delta of dsigma_dbeta*(q_v/q)*K_FV
sidewashWingDihedralSweep = (110+50*(hW/maxFuselageDiameter))*ClbetaGamma;

% Tail-off rolling moment coefficient due to sideslip when C_L = 0 (equation 11 Obert, thesis equation 3.12)
ClbetaWFNCL0 = ClbetaOverGamma*wingDihedral - (0.042*(zW/maxFuselageDiameter)...
    +0.0005*wingDihedral)*sqrt(wingAR)*(maxFuselageDiameter/wing.Span)^2;

% Sidewash due to rolling moment due to sideslip (equation 10, thesis equation 3.28 is wrong)
% delta of dsigma_dbeta
sidewashRollingMomentSideslip = -0.50*(ClbetaWFN-ClbetaWFNCL0);

% Sidewash due to flap deflection to landing position (equation 13 Obert)
% delta of dsigma_dbeta
sidewashFlapDeflection = -0.8*((flapSpan/wing.Span)-0.67)*(flapAngle/flapAngleLanding);

% Sidewash due to engine nacelles on the wing
% delta of dsigma_dbeta
% Simplification of the lower graph on I-103, explained on page 11/12 Obert
if NenginesWing > 0
    if flapAngle < 10
        sidewashWingNac = 0.03;
    else
        sidewashWingNac = -0.1;
    end
else
    sidewashWingNac = 0;
end

% Change in sidewash factor due to rear-fuselage engine nacelles
% delta of dsigma_dbeta
sidewashRearFuseNac = obertAppendixI56(rudderAngle,flapAngle,...
    zNacelle,maxFuselageDiameter,...
    xExhaust,VT.RootChord,...
    VT.Position(1)-VT.RootChord,NenginesFuse);

% Results for sidewash
sidewashTotal = (sidewashFuselage/qVqKFV)+(sidewashWingFuseInterference/qVqKFV)+...
    (sidewashWingDihedralSweep/qVqKFV)+sidewashRollingMomentSideslip+ ...
    sidewashFlapDeflection+sidewashWingNac+sidewashRearFuseNac;

%% Rolling moment for the horizontal tail
% Determination of the horizontal tail dihedral effect from Obert I-52
HTdihedralEffect = obertAppendixI52(HTAR,HTsweep,HTtaper);

% Calculation of the rolling moment derivative due to sideslip for the horizontal tail
% from Roskam, Airplane Flight Dynamics and Automatic Flight Controls, Part I
ClbetaH = HTdihedralEffect*HTdihedral*qVqKFV*((HTarea*HTspan)/(wingArea*wing.Span));

%% Sideforce, and rolling and yawing moments for the vertical tail only
% Adaption from Roskam, Airplane Flight Dynamics and Automatic Flight Controls, Part I
% Added factors K_FV & K_VH from the method of Obert
CybetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea);
CnbetaV = CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(1)-CGposition(1))/wing.Span);
ClbetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(3)-CGposition(3))/wing.Span);

%% Total sideforce, and rolling and yawing moments + goal values
CybetaC = CybetaWFN+CybetaV;
CnbetaC = CnbetaWFN+CnbetaV;
ClbetaC = ClbetaWFN+ClbetaH+ClbetaV;

% Values from Raymer fig 16.20:
CnbetaGoal = degtorad(0.1829*Mach^2-0.0389*Mach+0.0559);
ClbetaGoal = -0.5*CnbetaGoal;

obj.Results.Constraints.CnbetaC = CnbetaC;
obj.Results.Constraints.ClbetaC = ClbetaC;
obj.Results.Constraints.CnbetaGoal = CnbetaGoal;
obj.Results.Constraints.ClbetaGoal = ClbetaGoal;

%% Minimum achievable value for the maximum sideslip or maximum angle of attack of the vertical tail, from AMC 25.177
minSideslipC = sidewashTotal*asind((56/3.6)/velocity);
obj.Results.Constraints.minSideslipC = minSideslipC;

%% Dynamic stability: Dutch roll
% Calculation from Roskam: Airplane flight dynamics and automatic flight controls, Part I
% Estimation of radius of gyration and moments of inertia from Raymer: Design of Aircraft
mass = weight/ATM.Gravity;
q = 0.5*ATM.Density*velocity^2;

Rwf = RoskamVIfigure41(Mach,Re);
Rls = RoskamVIfigure42(Mach,wingSweepQC);
Cfw = RoskamVIfigure43(Mach,Re);
wingWettedArea = (2*wingArea)-(2*wingRootChord*maxFuselageDiameter); 
% the airfoil thickness location parameter (L') depends on the chordwise
% position of the airfoil maximum thickness location
% L'=1.2 for (t/c)_max at x_t >= 0.3 c
% L'=2 for (t/c)_max at x_t < 0.3 c
airfThicknLocPar = 2;
wingCD0 = Rwf*Rls*Cfw*(wingWettedArea/wingArea)*(1+airfThicknLocPar*wingTcRatio+100*wingTcRatio^4);

% estimation of the nondimensional radius of gyration for jet transports from Raymer table 16.1
if NenginesWing > 0 && NenginesWing < 3
%     Rx = 0.25;
%     Ry = 0.38;
    Rz = 0.46;
elseif NenginesWing > 2
%     Rx = 0.31;
%     Ry = 0.33;
    Rz = 0.45;
else
%     Rx = 0.24;
%     Ry = 0.36;
    Rz = 0.44;
end
% estimations of the moments of inertia from Raymer chapter 16
% Ixx = 0.25*wing.Span^2*mass*Rx^2;
% Iyy = 0.25*fuselage.Length^2*mass*Ry^2;
Izz = (((wing.Span+fuselage.Length)/2)^2)*(0.25*mass*Rz^2);

%wingSweepLE = atand(tand(wingSweep)+((1-wingTaper)/(wingAR*(1+wingTaper))));   % Vertical tail leading edge sweep
wingSweepLE = atand(tand(wingSweepQC) + wingRootChord/(2*wing.Span) * (1-wingTaper));   % Standard equation, with span = full span
Zwing = (wing.Span/6)*((1+2*wingTaper)/(1+wingTaper));        % Relative X-position of the MAC
wingMacPos = [wing.Position(1)+Zwing*tand(wingSweepLE), wing.Position(2), wing.Position(3)];  % Absolute position of the MAC                        % Absolute Y-position of the MAC
wingAeroCenterPos = [wingMacPos(1)+0.25*wingChord, wingMacPos(2), wingMacPos(3)]; % Quarter MAC position

CnrOverCL2rad = RoskamVIfigure1044(wingAeroCenterPos(1),CGposition(1),wingChord,wingSweepQC,wingTaper,wingAR);
CnrOverCD0rad = RoskamVIfigure1045(wingAeroCenterPos(1),CGposition(1),wingChord,wingSweepQC,wingAR);
CnrOverCL2 = CnrOverCL2rad*(pi/180);
CnrOverCD0 = CnrOverCD0rad*(pi/180);
Cyr = CLalphaV*(2*(VTaeroCenterPos(1)-CGposition(1))/wing.Span)*qVqKFV*(VT.Area/wingArea);
Cnrwf = CnrOverCL2*CL_Wing^2 + CnrOverCD0*wingCD0;
CnrV = -CLalphaV*((2*(VTaeroCenterPos(1)-CGposition(1))/(wing.Span^2))^2)*qVqKFV*(VT.Area/wingArea);
Cnr = Cnrwf+CnrV;

Nbeta = (CnbetaC*q*wingArea*wing.Span)/Izz;
Nr = (Cnr*q*wingArea*wing.Span^2)/(2*Izz*velocity);
Ybeta = (q*wingArea*CybetaC)/mass;
Yr = (q*wingArea*wing.Span*Cyr)/(2*mass*velocity);

wnd = sqrt(Nbeta+(Ybeta*Nr-Nbeta*Yr)/velocity);

zetadC = -(Nr+(Ybeta/velocity))/(2*wnd);
% zetad has to be larger than 0
obj.Results.Constraints.zetadG = zetadC;

%% One-engine out at take-off %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% at take-off speed (1.1 times stall speed)
% aftmost CG position
% maximum rudder position of 20 degrees
% add extra drag due to failed engine
% keep sideslip angle zero under these circumstances

% Calculations that are dependent on flight phase are repeated here and
% overwrite the previous results for cruise. 

% Flight phase dependent parameters
rudderAngle = rudderDeflectionGoal;
flapAngle = flapAngleTakeOff;
slatAngle = slatAngleTakeOff;
AoA = AoATakeOff;
ATM = seaATM;
weight = weights.HarmonicMission.MTOM*ATM.Gravity;
CGposition = weights.TotalCGHarmonic;

velocity = takeOffSpeed;  
Mach = velocity/ATM.SpeedOfSound;  
CL_Wing = weight/(0.5*ATM.Density*velocity^2*wingArea);                 % Wing lift coefficient: L/q*Sw

%% Endplate effect of the tail lift on the vertical tailplane

if(exist('HTdata.downwash.takeoff','var')==1)
    HTdownwash = HTdata.downwash.takeoff;     % Downwash at the horizontal tail during cruise, from the StabilizingSurfaceSizing module
else
    HTdownwash = 2.9+0.35*AoA;                % Downwash at the horizontal tail, approximation from Obert II
end
AoAHT = AoA + horizontalTail.Twists(1)-HTdownwash;    % Horizontal tailplane angle-of-attack, alpha_h [deg]
KVH = KVHah0 * (1-0.014*(AoAHT+AoAHTZeroLift)); 
KVHr = KVHb*KVHk; 
VT.AReff = VT.AR*KVH;
VTA = 2*VT.AReff;                               % Vertical tail aspect ratios for use in equations and figures that use wing aspect ratios

%% Lift curve slope
CLalphaV = obertAppendixI21(VTA,VT.SweepsQC,VT.Tapers);          % Gradient of vertical tailplane lift due to angle-of-attack, alternative notation of C_L_alpha_V is C_F_beta_V

%% Determination of the maximum lift and the angle of attack for maximum lift for the vertical tail
lowARfactor = (C1+1)*VTA*cosd(VT.SweepsLE);
if lowARfactor < 3 % Limit of datcom figure is AR=3
    VTaoaCLmax = datcomFigure413425(C1,C2,VTA,VT.SweepsLE,VT.Tapers,Mach);
    %CLmaxBase = datcomFigure413425(C1,dy,VTA,Tail.SweepsLE,Mach);
    %deltaCL = datcomFigure413424a(C2,VTA,Tail.SweepsLE,Mach);
    %CLmaxV = CLmaxBase + DeltaCLmax;
else
    M1 = 0.2;
    M2 = M1/cosd(VT.SweepsLE);
    V1 = M2*ATM.SpeedOfSound;
    Rc = (ATM.Density*V1*VT.MAC)/ATM.DynamicViscosity*10^-6;    % Reynolds number
    afClmaxV = obj.airfoilCLmax(verticalTail.Sections(1),Rc,M1);
    CLratio = datcomFigure413421a(Inputs.Sharpness,VT.SweepsLE);
    deltaCL = datcomFigure413422(Inputs.Sharpness,VT.SweepsLE,Mach);
    CLmaxV = afClmaxV*CLratio+deltaCL;
    deltaAlphaCLmax = datcomFigure413421b(Inputs.Sharpness,VT.SweepsLE);
    VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
end

%% Effect of dorsal fin
% Change in lift curve slope of the vertical tail due to a dorsal fin, based on graphs on I-38
% Displacement of the vertical tailplane aerodynamic center due to a dorsal
% fin, based on graphs on I-25 to I-38
AllParts = obj.Aircraft.findPart('AllParts');
for i = 1:length(AllParts)
    if isa(AllParts{i},'DorsalFin')
        dorsalFin = obj.VTdorsal(VT);       % get DorsalFin object and update to current VT planform
        DFarea = dorsalFin.Area;
        KdfXac = -1.724*(DFarea/VT.Area);   % linear relation deduced from I-38 top figure
        VTdeltaXac = KdfXac*VT.MAC;            % forward movent of the aerodynamic center of the vertical tail
        VTaeroCenterPos = [VT.MAC_QCposition(1)+VTdeltaXac, VT.MAC_QCposition(2), VT.MAC_QCposition(3)];
        if lowARfactor >= 4
            VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
        end
        VTaoaCLmax = VTaoaCLmax + 7;            % based on I-25 to I-34
        break
    else
        VTaeroCenterPos = VT.MAC_QCposition;
    end
end
VTaoaCLmaxOEI = VTaoaCLmax;
obj.Results.Constraints.VTaoaCLmaxOEI = VTaoaCLmaxOEI;

%% Flap deflection coefficients
[DeltaCybetaFL,DeltaCnbetaFL] = obertAppendixI14(rudderAngle,flapAngle);
DeltaClbetaFL = rollingMomentChangeFlapDeflection(AoA,flapAngle,NenginesWing);

%% Tail-off sideforce 
% Or sideforce due to sideslip derivative: C_y_beta
% Interference factor K_i derived from graph on page I-15
% z_W/(d/2) is always between -1 and 1 when the wing is attached to the body
% and thus within the limits of the graph on page I-15
if zW/(maxBodyHeightAtWing/2) > 0
    wingBodyInterferenceFactor = 0.49*(zW/(maxBodyHeightAtWing/2))+1; 
else
    wingBodyInterferenceFactor = -0.85*(zW/(maxBodyHeightAtWing/2))+1;
end

CybetaWFN = -(maxFuselageCrossSection/wingArea)*wingBodyInterferenceFactor*...
    (2*pi/180)-0.0001*wingDihedral+DeltaCybetaFL-0.00175*NenginesWing-0.00025*NenginesFuse;

%%%% Tail-off yawing moment
% Or yawing moment due to sideslip derivative: C_n_beta
% Interference factor derived from graphs on Datcom 5.2.3.1-8
% and Datcom 5.2.3.1-9
 
% From Datcom 5.2.3.1-9, thesis figure A.3
Re = (ATM.Density*velocity*fuselage.Length)/ATM.DynamicViscosity;    % Reynolds number
R = Re*10^-6;
KRl = 0.2047*log(R)+1;     % Effect of fuselage Reynolds number on wing-body C_n_beta

CnbetaWFN = -KN*KRl*(bodySideArea/wingArea)*(fuselage.Length/wing.Span)+DeltaCnbetaFL;

%% Tail-off rolling moment coefficient due to sideslip
ClbetaWFN = ClbetaOverCLW*(CL_Wing/(180/pi)) + ClbetaOverGamma*wingDihedral...
    - (0.042*(zW/maxFuselageDiameter)+0.0005*wingDihedral)* ...
    sqrt(wingAR)*(maxFuselageDiameter/wing.Span)^2+DeltaClbetaFL;

%% Sidewash

% Dynamic pressure ratio times lift carry-over factor for the vertical
% tailplane on the fuselage, with no dorsal fin
qVqKFV = obertAppendixI71(flapAngle,slatAngle,AoA,NenginesFuse);

% Sidewash due to rolling moment due to sideslip
sidewashRollingMomentSideslip = 50*(ClbetaWFN-ClbetaWFNCL0);

% Sidewash due to flap deflection to landing position
sidewashFlapDeflection = -0.8*((flapSpan/wing.Span)-0.67)*(flapAngle/flapAngleLanding);

% Sidewash due to engine nacelles on the wing
% Simplification of the lower graph on I-103
if NenginesWing > 0
    if flapAngle < 10
        sidewashWingNac = 0.03;
    else
        sidewashWingNac = -0.1;
    end
else
    sidewashWingNac = 0;
end

% Change in sidewash factor due to rear-fuselage engine nacelles
sidewashRearFuseNac = obertAppendixI56(rudderAngle,flapAngle,...
    zNacelle,maxFuselageDiameter,...
    xExhaust,VT.RootChord,...
    VT.Position(1)-VT.RootChord,NenginesFuse);

% Results for sidewash
sidewashTotal = (sidewashFuselage/qVqKFV)+(sidewashWingFuseInterference/qVqKFV)+...
    (sidewashWingDihedralSweep/qVqKFV)+sidewashRollingMomentSideslip+ ...
    sidewashFlapDeflection+sidewashWingNac+sidewashRearFuseNac;

%% Rudder deflection 
crcv = rudderChord/VT.MAC;
cldcla = -2.5*crcv^2+2.75*crcv;                         % See graph on the upper right of I-122

lVDF = VTaeroCenterPos(1)-CGposition(1);                % Effective vertical tailplane yawing moment arm including dorsal fin, for Fokker models measured from x=0.3*c_W
% Side force due to rudder deflection                
CydeltaR = CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea);   % Sideforce due to rudder deflection derivative
% CymaxdeltaR = 0.9*CydeltaR*rudderDeflectionGoal;                   % Maximum sideforce due to rudder deflection

% Yawing moment due to rudder deflection                
CndeltaR = -CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea)...
    *((lVDF+0.3*VT.MAC)/wing.Span); 
% CnmaxdeltaR = 0.9*CndeltaR*rudderDeflectionGoal;                   % Maximum yawing moment due to rudder deflection

% Rolling moment due to rudder deflection
zvs = VTaeroCenterPos(3)-CGposition(3);                % Effective vertical tailplane yawing moment arm
CldeltaR = CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea)...
    *(zvs/wing.Span);

%% Aileron deflection
% Rolling moment due to aileron deflection, calculated with the method from
% Raymer

aileronLiftIncrementRad = raymerFigure166(aileronChord,wingChord,wingTcRatio);
aileronLiftIncrement = aileronLiftIncrementRad/(180/pi); % convert per radian to per degree
aileronDeflectionCorrection = raymerFigure167(aileronChord,wingChord,aileronDeflection);

aileronSpan = aileronSpanCoeff*wing.Span;
aileronPositionY = aileronYpositionCoeff*wing.Span;
% create calculation for wingchord and flap hinge line sweep at i
Y = zeros(1,100);       % y-position of the specific flap section
Ka = zeros(1,100);
c = zeros(1,100);       % wing chord at the specific flap section
S = zeros(1,100);       % wing surface of the specific flap section
for i = 1:1:100;
    Y(i) = aileronPositionY - 0.01*0.5*aileronSpan + i*0.01*0.5*aileronSpan;
    c(i) = wingRootChord-((wingRootChord-wingTipChord)/(0.5*wing.Span))*Y(i);
    S(i) = 0.01*0.5*aileronSpan*c(i);
    L = wingSweepQC;
    Ka(i) = 0.85*aileronLiftIncrement*Y(i)*S(i)*cosd(L);
end
CldeltaA = (2*aileronDeflectionCorrection*sum(Ka))/(wingArea*wing.Span);
CndeltaA = -0.2*CL_Wing*CldeltaA;       % Yawing moment due to aileron deflection
CydeltaA = 0;                       % Negligible according to Roskam AFDAAFC, page 111

%% Rolling moment for the horizontal tail
ClbetaH = HTdihedralEffect*HTdihedral*qVqKFV*((HTarea*HTspan)/(wingArea*wing.Span));

%% Sideforce, rolling and yawing moments for the vertical tail only
CybetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea);
CnbetaV = CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(1)-CGposition(1))/wing.Span);
ClbetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(3)-CGposition(3))/wing.Span);

%% Total sideforce, rolling and yawing moments
Cybeta = CybetaWFN+CybetaV;
Cnbeta = CnbetaWFN+CnbetaV;
Clbeta = ClbetaWFN+ClbetaH+ClbetaV;
CnbetaOEI = Cnbeta;
obj.Results.Constraints.CnbetaOEI = CnbetaOEI;

%% Rudder deflection for OEI + sideslip constraint
engineThrust = engineThrust(1);
enginePositionsY = enginePositions(2,:);
enginePositionY = max(enginePositionsY);

matrix = [Cybeta CydeltaA CydeltaR;...
    Clbeta CldeltaA CldeltaR;...
    Cnbeta CndeltaA CndeltaR];
F = [0;0;-(Keod*engineThrust*enginePositionY)/(q*wingArea*wing.Span)];
angles = matrix\F;
rudderDeflectionOEI = angles(3);

maxSideSlip = ((Keod*engineThrust*enginePositionY)/(Cnbeta*q*wingArea*wing.Span));
aileronDeflectionOEI = (-Clbeta*maxSideSlip)/CldeltaA;

maxSideSlipVT = maxSideSlip*sidewashTotal;
if maxSideSlipVT > 25
    maxSideSlipVT = 25;
end
if maxSideSlipVT > minSideslip*sidewashTotal && maxSideSlipVT > sidewashTotal*asind((56/3.6)/velocity)
    minSideslipOEI = maxSideSlipVT;
elseif asind((56/3.6)/velocity) > minSideslip
    minSideslipOEI = sidewashTotal*asind((56/3.6)/velocity);
else
    minSideslipOEI = sidewashTotal*minSideslip;
end

obj.Results.Constraints.minSideslipOEI = minSideslipOEI;
obj.Results.Constraints.aileronDeflectionOEI = aileronDeflectionOEI;
obj.Results.Constraints.rudderDeflectionOEI = rudderDeflectionOEI;

%% Dynamic stability: Dutch roll

mass = weight/ATM.Gravity;
q = 0.5*ATM.Density*velocity^2;

Rwf = RoskamVIfigure41(Mach,Re);
Rls = RoskamVIfigure42(Mach,wingSweepQC);
Cfw = RoskamVIfigure43(Mach,Re);
wingWettedArea = (2*wingArea)-(2*wingRootChord*maxFuselageDiameter);
% the airfoil thickness location parameter (L') depends on the chordwise
% position of the airfoil maximum thickness location
% L'=1.2 for (t/c)_max at x_t >= 0.3 c
% L'=2 for (t/c)_max at x_t < 0.3 c
airfThicknLocPar = 2;
wingCD0 = Rwf*Rls*Cfw*(wingWettedArea/wingArea)*(1+airfThicknLocPar*wingTcRatio+100*wingTcRatio^4);

% estimation of the nondimensional radius of gyration for jet transports from Raymer table 16.1
if NenginesWing > 0 && NenginesWing < 3
%     Rx = 0.25;
%     Ry = 0.38;
    Rz = 0.46;
elseif NenginesWing > 2
%     Rx = 0.31;
%     Ry = 0.33;
    Rz = 0.45;
else
%     Rx = 0.24;
%     Ry = 0.36;
    Rz = 0.44;
end
% estimations of the moments of inertia from Raymer chapter 16
% Ixx = 0.25*wing.Span^2*mass*Rx^2;
% Iyy = 0.25*fuselage.Length^2*mass*Ry^2;
Izz = (((wing.Span+fuselage.Length)/2)^2)*(0.25*mass*Rz^2);

%wingSweepLE = atand(tand(wingSweep)+((1-wingTaper)/(wingAR*(1+wingTaper))));   % Vertical tail leading edge sweep
wingSweepLE = atand(tand(wingSweepQC) + wingRootChord/(2*wing.Span) * (1-wingTaper));   % Standard equation, with span = full span
Zwing = (wing.Span/6)*((1+2*wingTaper)/(1+wingTaper));        % Relative X-position of the MAC
wingMacPos = [wing.Position(1)+Zwing*tand(wingSweepLE), wing.Position(2), wing.Position(3)];  % Absolute position of the MAC                        % Absolute Y-position of the MAC
wingAeroCenterPos = [wingMacPos(1)+0.25*wingChord, wingMacPos(2), wingMacPos(3)]; % Quarter MAC position

CnrOverCL2rad = RoskamVIfigure1044(wingAeroCenterPos(1),CGposition(1),wingChord,wingSweepQC,wingTaper,wingAR);
CnrOverCD0rad = RoskamVIfigure1045(wingAeroCenterPos(1),CGposition(1),wingChord,wingSweepQC,wingAR);
CnrOverCL2 = CnrOverCL2rad*(pi/180);
CnrOverCD0 = CnrOverCD0rad*(pi/180);
Cyr = CLalphaV*(2*(VTaeroCenterPos(1)-CGposition(1))/wing.Span)*qVqKFV*(VT.Area/wingArea);
Cnrwf = CnrOverCL2*CL_Wing^2 + CnrOverCD0*wingCD0;
CnrV = -CLalphaV*((2*(VTaeroCenterPos(1)-CGposition(1))/(wing.Span^2))^2)*qVqKFV*(VT.Area/wingArea);
Cnr = Cnrwf+CnrV;
% or 
% Cnr = -2*qVqKFV*(Tail.Area/wingArea)*CLalphaV*((VTaeroCenterPos(1)-CGposition(1))/wingChord)^2- (wingCD/4);

Nbeta = (Cnbeta*q*wingArea*wing.Span)/Izz;
Nr = (Cnr*q*wingArea*wing.Span^2)/(2*Izz*velocity);
Ybeta = (q*wingArea*Cybeta)/mass;
Yr = (q*wingArea*wing.Span*Cyr)/(2*mass*velocity);

wnd = sqrt(Nbeta+(Ybeta*Nr-Nbeta*Yr)/velocity);

zetadOEI = -(Nr+(Ybeta/velocity))/(2*wnd);
% zetad has to be larger than 0
obj.Results.Constraints.zetadOEI = zetadOEI;

%% Crosswind at landing

% Flight phase dependent parameters
rudderAngle = rudderDeflectionGoal;
flapAngle = flapAngleLanding;
slatAngle = slatAngleLanding;
AoA = AoALanding;
ATM = seaATM;
weight = weights.HarmonicMission.MLM*ATM.Gravity;
CGposition = weights.OEM_CG;

velocity = takeOffSpeed;
Mach = velocity/ATM.SpeedOfSound;
CL_Wing = weight/(0.5*ATM.Density*velocity^2*wingArea);     % Wing lift coefficient: L/q*Sw

%% Endplate effect of horizontal tail and fuselage on vertical tail
if(exist('HTdata.downwash.landing','var')==1)
    HTdownwash = HTdata.downwash.landing;     % Downwash at the horizontal tail during cruise, from the StabilizingSurfaceSizing module
else
    HTdownwash = 4.7+0.37*AoA;                % Downwash at the horizontal tail, approximation from Obert II
end
AoAHT = AoA + horizontalTail.Twists(1)-HTdownwash;    % Horizontal tailplane angle-of-attack, alpha_h [deg]KVH = KVHah0 * (1-0.014*(AoAHT+AoAHTZeroLift)); % endplate effect of the tail lift on the vertical tailplane
KVH = KVHah0 * (1-0.014*(AoAHT+AoAHTZeroLift)); 
KVHr = KVHb*KVHk; 
VT.AReff = VT.AR*KVH;
VTA = 2*VT.AReff;                               % Vertical tail aspect ratios for use in equations and figures that use wing aspect ratios

%% Lift curve slope
CLalphaV = obertAppendixI21(VTA,VT.SweepsQC,VT.Tapers);          % Gradient of vertical tailplane lift due to angle-of-attack, alternative notation of C_L_alpha_V is C_F_beta_V

%% Determination of the maximum lift and the angle of attack for maximum lift for the vertical tail
lowARfactor = (C1+1)*VTA*cosd(VT.SweepsLE);
if lowARfactor < 3 % Limit of datcom figure is AR=3
    VTaoaCLmax = datcomFigure413425(C1,C2,VTA,VT.SweepsLE,VT.Tapers,Mach);
else
    M1 = 0.2;
    M2 = M1/cosd(VT.SweepsLE);
    V1 = M2*ATM.SpeedOfSound;
    Rc = (ATM.Density*V1*VT.MAC)/ATM.DynamicViscosity*10^-6;    % Reynolds number
    afClmaxV = obj.airfoilCLmax(verticalTail.Sections(1),Rc,M1);
    CLratio = datcomFigure413421a(Inputs.Sharpness,VT.SweepsLE);
    deltaCL = datcomFigure413422(Inputs.Sharpness,VT.SweepsLE,Mach);
    CLmaxV = afClmaxV*CLratio+deltaCL;
    deltaAlphaCLmax = datcomFigure413421b(Inputs.Sharpness,VT.SweepsLE);
    VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
end

%% Effect of dorsal fin
% Change in lift curve slope of the vertical tail due to a dorsal fin, based on graphs on I-38
% Displacement of the vertical tailplane aerodynamic center due to a dorsal
% fin, based on graphs on I-25 to I-38
AllParts = obj.Aircraft.findPart('AllParts');
for i = 1:length(AllParts)
    if isa(AllParts{i},'DorsalFin')
        dorsalFin = obj.VTdorsal(VT);       % get DorsalFin object and update to current VT planform
        DFarea = dorsalFin.Area;
        KdfXac = -1.724*(DFarea/VT.Area);   % linear relation deduced from I-38 top figure
        VTdeltaXac = KdfXac*VT.MAC;            % forward movent of the aerodynamic center of the vertical tail
        VTaeroCenterPos = [VT.MAC_QCposition(1)+VTdeltaXac, VT.MAC_QCposition(2), VT.MAC_QCposition(3)];
        if lowARfactor >= 4
            VTaoaCLmax = (CLmaxV/CLalphaV)+ deltaAlphaCLmax;
        end
        VTaoaCLmax = VTaoaCLmax + 7;            % 7 is estimation based on I-25 to I-34
        break
    else
        VTaeroCenterPos = VT.MAC_QCposition;
    end
end
VTaoaCLmaxCW = VTaoaCLmax;
obj.Results.Constraints.VTaoaCLmaxCW = VTaoaCLmaxCW;

%% Flap deflection coefficients
[DeltaCybetaFL,DeltaCnbetaFL] = obertAppendixI14(rudderAngle,flapAngle);
DeltaClbetaFL = rollingMomentChangeFlapDeflection(AoA,flapAngle,NenginesWing);

%% Tail-off sideforce 
% Or sideforce due to sideslip derivative: C_y_beta
% Interference factor K_i derived from graph on page I-15
% zw/(d/2) is always between -1 and 1 when the wing is attached to the body
% and thus within the limits of the graph on page I-15
if zW/(maxBodyHeightAtWing/2) > 0
    wingBodyInterferenceFactor = 0.49*(zW/(maxBodyHeightAtWing/2))+1; 
else
    wingBodyInterferenceFactor = -0.85*(zW/(maxBodyHeightAtWing/2))+1;
end

CybetaWFN = -(maxFuselageCrossSection/wingArea)*wingBodyInterferenceFactor*...
    (2*pi/180)-0.0001*wingDihedral+DeltaCybetaFL-0.00175*NenginesWing-0.00025*NenginesFuse;

%%%% Tail-off yawing moment
% Or yawing moment due to sideslip derivative: C_n_beta
% Interference factor derived from graphs in Datcom 5.2.3.1-8
% and Datcom 5.2.3.1-9

% From Datcom 5.2.3.1-9
Re = (ATM.Density*velocity*fuselage.Length)/ATM.DynamicViscosity;    % Reynolds number
R = Re*10^-6;
KRl = 0.2047*log(R)+1;      % Effect of fuselage Reynolds number on wing-body C_n_beta

CnbetaWFN = -KN*KRl*(bodySideArea/wingArea)*(fuselage.Length/wing.Span)+DeltaCnbetaFL;

%% Tail-off rolling moment coefficient due to sideslip
ClbetaWFN = ClbetaOverCLW*(CL_Wing/(180/pi)) + ClbetaOverGamma*wingDihedral...
    - (0.042*(zW/maxFuselageDiameter)+0.0005*wingDihedral)*sqrt(wingAR) ...
    *(maxFuselageDiameter/wing.Span)^2+DeltaClbetaFL;

%% Sidewash

% Dynamic pressure ratio times lift carry-over factor for the vertical
% tailplane on the fuselage, with no dorsal fin
qVqKFV = obertAppendixI71(flapAngle,slatAngle,AoA,NenginesFuse);

% Sidewash due to rolling moment due to sideslip
sidewashRollingMomentSideslip = 50*(ClbetaWFN-ClbetaWFNCL0);

% Sidewash due to flap deflection to landing position
sidewashFlapDeflection = -0.8*((flapSpan/wing.Span)-0.67)*(flapAngle/flapAngleLanding);

% Sidewash due to engine nacelles on the wing
% Simplification of the lower graph on I-103
if NenginesWing > 0
    if flapAngle < 10
        sidewashWingNac = 0.03;
    else
        sidewashWingNac = -0.1;
    end
else
    sidewashWingNac = 0;
end

% Change in sidewash factor due to rear-fuselage engine nacelles
sidewashRearFuseNac = obertAppendixI56(rudderAngle,flapAngle,...
    zNacelle,maxFuselageDiameter,...
    xExhaust,VT.RootChord,...
    VT.Position(1)-VT.RootChord,NenginesFuse);

% Results for sidewash
sidewashTotal = (sidewashFuselage/qVqKFV)+(sidewashWingFuseInterference/qVqKFV)+...
    (sidewashWingDihedralSweep/qVqKFV)+sidewashRollingMomentSideslip+sidewashFlapDeflection+...
    sidewashWingNac+sidewashRearFuseNac;

%% Rudder deflection
crcv = rudderChord/VT.MAC;
cldcla = -2.5*crcv^2+2.75*crcv;                         % See graph on the upper right of I-122

lVDF = VTaeroCenterPos(1)-CGposition(1);                % Effective vertical tailplane yawing moment arm including dorsal fin, for Fokker models measured from x=0.3*c_W
% Side force due to rudder deflection                
CydeltaR = CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea);   % Sideforce due to rudder deflection derivative
% CymaxdeltaR = 0.9*CydeltaR*rudderDeflectionGoal;                   % Maximum sideforce due to rudder deflection

% Yawing moment due to rudder deflection                
CndeltaR = -CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea)...
    *((lVDF+0.3*VT.MAC)/wing.Span);                       % Yawing moment due to rudder deflection derivative
% CnmaxdeltaR = 0.9*CndeltaR*rudderDeflectionGoal;                   % Maximum yawing moment due to rudder deflection

zvs = VTaeroCenterPos(3)-CGposition(3);                % Effective vertical tailplane yawing moment arm
% CldeltaR = CLalphaV*qVqKFV*cldcla*KVHr*(SVR/wingArea)...
%     *(zvs/wing.Span);

%% Aileron deflection
% Rolling moment due to aileron deflection, calculated with the method from
% Raymer

aileronLiftIncrementRad = raymerFigure166(aileronChord,wingChord,wingTcRatio);
aileronLiftIncrement = aileronLiftIncrementRad/(180/pi); % convert per radian to per degree
aileronDeflectionCorrection = raymerFigure167(aileronChord,wingChord,aileronDeflection);

aileronSpan = aileronSpanCoeff*wing.Span;
aileronPositionY = aileronYpositionCoeff*wing.Span;
% create calculation for wingchord and flap hinge line sweep at i
Y = zeros(1,100);
Ka = zeros(1,100);
c = zeros(1,100);
S = zeros(1,100);
for i = 1:1:100;
    Y(i) = aileronPositionY - 0.01*0.5*aileronSpan + i*0.01*0.5*aileronSpan;
    c(i) = wingRootChord-((wingRootChord-wingTipChord)/(0.5*wing.Span))*Y(i);
    S(i) = 0.01*0.5*aileronSpan*c(i);
    L = wingSweepQC;
    Ka(i) = 0.85*aileronLiftIncrement*Y(i)*S(i)*cosd(L);
end
CldeltaA = (2*aileronDeflectionCorrection*sum(Ka))/(wingArea*wing.Span);     % Rolling moment due to aileron deflection
CndeltaA = -0.2*CL_Wing*CldeltaA;                   % Yawing moment due to aileron deflection

%% Rolling moment for the horizontal tail
ClbetaH = HTdihedralEffect*HTdihedral*qVqKFV*((HTarea*HTspan)/(wingArea*wing.Span));

%% Sideforce, rolling and yawing moments for the vertical tail only
CybetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea);
CnbetaV = CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(1)-CGposition(1))/wing.Span);
ClbetaV = -CLalphaV*sidewashTotal*qVqKFV*(VT.Area/wingArea)...
    *((VTaeroCenterPos(3)-CGposition(3))/wing.Span);

%% Total sideforce, rolling and yawing moments
CybetaCW = CybetaWFN+CybetaV;
CnbetaCW = CnbetaWFN+CnbetaV;
ClbetaCW = ClbetaWFN+ClbetaH+ClbetaV;
obj.Results.Constraints.CnbetaCW = CnbetaCW;

%% Rudder deflection during crosswind landing + sideslip constraint
rudderDeflectionCW = (CnbetaCW*sideslip + CndeltaA*-aileronDeflection)/-CndeltaR;

if asind((56/3.6)/velocity) > minSideslip
    minSideslipCW = sidewashTotal*asind((56/3.6)/velocity);
else
    minSideslipCW = sidewashTotal*minSideslip;
end

obj.Results.Constraints.minSideslipCW = minSideslipCW;
obj.Results.Constraints.rudderDeflectionCW = rudderDeflectionCW;

%% Nonlinear constraints vector
tipStallBoundary = raymerFigure420(VT.SweepsQC);
obj.Results.Constraints.tipStallBoundary = tipStallBoundary;

% Normalization factors (same order of magnitude is sufficient)
Cnbeta_norm = 0.005;

% Constraints for the constraints vector
conCnbetaC = 1-CnbetaC/CnbetaGoal;
conCnbetaOEI = -1*CnbetaOEI/Cnbeta_norm;
conCnbetaCW = -1*CnbetaCW/Cnbeta_norm;
conRudderOEI = rudderDeflectionOEI/rudderDeflectionGoal-1;
conRudderCW = rudderDeflectionCW/rudderDeflectionGoal-1;
conSideslipC = 1-VTaoaCLmaxG/minSideslipC;
conSideslipOEI = 1-VTaoaCLmaxOEI/minSideslipOEI;
conSideslipCW = 1-VTaoaCLmaxCW/minSideslipCW;
conTipStall = VT.AR*2/tipStallBoundary-1;
if strcmp(tailType,'ttail')
    conTipChord = 1-1.1*VT.TipChord/Inputs.HTrootChord; % 10% margin
else
    conTipChord = -1;
end

% Unused constraints
conClbetaC = 1-ClbetaC/ClbetaGoal;
conAileronOEI = aileronDeflectionOEI/25-1;
conDutchC = -1*zetadC;      % Dutch roll during cruise
conDutchOEI = -1*zetadOEI;  % Dutch roll during take-off

c = [conCnbetaOEI,conCnbetaC,conCnbetaCW,conRudderOEI,conRudderCW,...
    conSideslipC,conSideslipOEI,conSideslipCW,conTipChord,conTipStall];

% In case of bugs, stop code to check results
if any(isnan(c))
    keyboard
end

ceq = [];

end
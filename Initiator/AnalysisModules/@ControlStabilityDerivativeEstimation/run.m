

function run(obj)
% Function Calculating the Stability and Control Derivatives of the
% aircraft using Roskam. Based on the work of T. Mutluay, modified by D.
% Decloedt

% NOTE OF CAUTION
% ---------------
% This code should only be applied to aircraft with a cruise mach below
% 0.9. For higher Mach Numbers the downwash prediction method of Ref. 9
% (see Roskam VI) should be used!

% HARDCODED
e = 0.85 ;                                                                   % oswald factor 
%% Call Aircraft Parts and Weight Estimation Results
MainWing = obj.Aircraft.findPart('MainWing');
HTail = obj.Aircraft.findPart('horizontaltail') ;
VTail = obj.Aircraft.findPart('verticaltail') ;
Canard = obj.Aircraft.findPart('canard');

% Overall Parameters
% Convert into imperial units for Roskam
[imp,aero] =  Imperial(obj);

% convert into imperial units, hardcoded for CII (FOR VALIDATION ONLY, ALWAYS LEAVE COMMENTED!) 
% [imp,aero] =  ImperialCII(obj);

[aero] = getArfoilProperties(obj,aero);

% Call the AVL results and store in aero
AVLResults = obj.Controller.getModuleResults('AVLVLM');
aero.alpha = AVLResults.DesignCruise.Cruise.Alpha;                          % Angle of Attack

% Display warning if AoA is negative and hardcode AoA
if aero.alpha <=0
    warning('AoA from AVLVLM is negative, AoA is set to 1 deg')
    aero.alpha = 1;
end

aero.sideslip = AVLResults.DesignCruise.Cruise.Beta;                        % Angle of sideslip
imp.e = AVLResults.DesignCruise.Cruise.Oswald;                              % Oswald factor for the wing

%Put Harcoded factors in structures
imp.e = e;                                                                  % Oswald factor for the entire aircraft
imp.eh = e;                                                                 % Span efficiency factor HTail 

% Calculate SS CL and store in aero
aero.CL1 = imp.MTOM/(aero.q*imp.EqWing.Area);                               % Eqn 10.6
    
%% HORIZONTAL TAIL
% Horizontal tail lift curve slope
if ~isempty(HTail)
    CL_alpha_ht = 2*pi*imp.HTail.AR/(2+sqrt((imp.HTail.AR^2*aero.Beta^2/...     %eqn8.22
        aero.k_HTail^2)*(1+(tand(imp.HTail.SweepMid(1)))^2/aero.Beta^2)+4));
    aero.CL_alpha_ht = CL_alpha_ht;
    Ratio_FHF = obj.FigRatioFHF(imp);
else
    Ratio_FHF = 1;                                                         
end

%% VERTICAL TAIL
if ~isempty(VTail)
    % the ratio of vertical tail AR in the presence of the fuselage to isolated one (Fig10.14)
    Ratio_FI = obj.FigRatioFI(imp);
    % factor accounts for relative size of horizontal and vertical tail (Fig10.16)
    Kvh = obj.FigKvh(imp); 
    % The effective vertical tail aspect ratio
    VTAR_eff = Ratio_FI*imp.VTail.AR*(1+Kvh*(Ratio_FHF-1));
    % Vertical tail lift curve slope
    CL_alpha_vt = 2*pi*VTAR_eff/(2+sqrt((VTAR_eff^2*aero.Beta^2/...         % eqn8.22
        aero.k_VTail^2)*(1+(tand(imp.VTail.SweepMid(1)))^2/aero.Beta^2)+4));
    aero.CL_alpha_vt = CL_alpha_vt;
end
%% CANARD
if ~isempty(Canard)
    % Canard lift curve slope
    CL_alpha_c = 2*pi*imp.Canard.AR/(2+sqrt((imp.Canard.AR*aero.Beta...     % eqn8.22
        /aero.k_HTail)^2*(1+(tand(imp.Canard.SweepMid(1)))^2/aero.Beta^2)+4));
    aero.CL_alpha_c = CL_alpha_c;
end

%% Wing
% Wing lift curve slope
CL_alpha_wing = 2*pi*imp.EqWing.AR/(2+sqrt((imp.EqWing.AR^2*aero.Beta^2/... %eqn8.22
    aero.k_Wing^2)*(1+(tand(imp.EqWing.SweepMid))^2/aero.Beta^2)+4)); 
aero.CL_alpha_wing = CL_alpha_wing;

% Wing lift curve slope at Mach = 0
CL_alpha_wing_M0 = 2*pi*imp.EqWing.AR/(2+sqrt((imp.EqWing.AR^2/...          %eqn8.22
    aero.k_Wing^2)*(1+(tand(imp.EqWing.SweepMid))^2)+4));
aero.CL_alpha_wing_M0 = CL_alpha_wing_M0;

% wing-fuselage interference factor
Rwf = obj.FigRwf(imp,aero) ; % Fig 4.1

% lifting surface correction factor
RLS = obj.FigRLS(imp,aero); % Fig 4.2 

% turbulent flat plate friction coefficient
cf_wing = obj.FigSFC(aero); % Fig 4.3

% airfoil parameters
Sections = MainWing.Sections;

% Section chords
SectionChord = imp.MainWing.Chords;

MaximumThicknessLocation = zeros(length(Sections),1);
for til = 1:length(Sections)
    [~,~,Shared] = Sections(til).resampleAirfoil(100);
    [~,idx] = max(Shared(:,4));
    MaximumThicknessLocation(til) = Shared(idx,1)/Shared(end,1);
end

% airfoil thickness location parameter (Figure 4.4)
if MaximumThicknessLocation >= 0.03*imp.MainWing.MeanChord
    ATLP = 1.2 ;
else
    ATLP = 2.0 ;
end

DesiredSectionPositions = 0:0.1:1 ;
% interpolate chords
chords = interp1(MainWing.SectionPositions,SectionChord,DesiredSectionPositions) ;
% interpolate tc
tc = interp1(MainWing.SectionPositions,MainWing.TcRatios,DesiredSectionPositions) ;
% the tc at the mean chord
[~,Tmean] = min(abs(imp.MainWing.MeanChord-chords));
SLmean = chords(Tmean);
rowmean = find(chords==SLmean) ;
TcRatio_MeanChord = tc(rowmean) ;

% drag coefficient
CD0_wing = Rwf*RLS*cf_wing*(1+ATLP*TcRatio_MeanChord+100*...                % Eqn 4.6
    (TcRatio_MeanChord)^4)*imp.MainWing.WettedArea/imp.MainWing.Area ;
aero.CD0_wing = CD0_wing;

% horizontal tail dynamic pressure ratio eta_h = qh/q 8.1.5.2
if ~isempty(HTail)
% AE3201, Lecture 4, slide 26                                                                    
    Location = obj.Aircraft.Parts.HorizontalStabiliser.Location;
    if strcmp(Location,'Fuselage')
        imp.eta_ht = 0.85;                                                  
    else
        imp.eta_ht = 0.95;
    end
end

if ~isempty(Canard)
% canard dynamic pressure ratio eta_c 8.1.5.2
% for jet airplanes 
imp.eta_c = 1;
end

%% Calculate the Steady State
% Call the drag module's results
obj.Results.SS = obj.getSteadyState(aero);

%% Estimate the STABILITY DERIVATIVES
% Angle of attack derivatives
AngleofAttackDerivatives = obj.CalculateAngleofAttackDerivatives(imp,aero); 
obj.StabilityDerivatives.CDalpha = AngleofAttackDerivatives.CDalpha;
obj.StabilityDerivatives.CLalpha = AngleofAttackDerivatives.CLalpha;
obj.StabilityDerivatives.Cmalpha = AngleofAttackDerivatives.Cmalpha;

% Rate of angle of attack derivatives
obj.StabilityDerivatives.CDalphadot = AngleofAttackDerivatives.CDalphadot;
obj.StabilityDerivatives.CLalphadot = AngleofAttackDerivatives.CLalphadot;
obj.StabilityDerivatives.Cmalphadot = AngleofAttackDerivatives.Cmalphadot;

% Speed derivatives
SpeedDerivatives = obj.CalculateSpeedDerivatives(imp,aero);
obj.StabilityDerivatives.CDu = SpeedDerivatives.CDu;
obj.StabilityDerivatives.CTxu = SpeedDerivatives.CTxu;

%Angle of sidelslip derivatives
AngleofSideslipDerivatives = obj.CalculateAngleofSideslipDerivatives(imp,aero);
obj.StabilityDerivatives.Cybeta = AngleofSideslipDerivatives.Cybeta;
obj.StabilityDerivatives.Clbeta = AngleofSideslipDerivatives.Clbeta;
obj.StabilityDerivatives.Cnbeta = AngleofSideslipDerivatives.Cnbeta;
Cybeta_vt = AngleofSideslipDerivatives.Cybeta_vt;                           

% Roll rate derivatives
[RollRateDerivatives,aero] =  obj.CalculateRollRateDerivatives(imp,aero,Cybeta_vt);
obj.StabilityDerivatives.Cyp = RollRateDerivatives.Cyp;
obj.StabilityDerivatives.Clp = RollRateDerivatives.Clp;
obj.StabilityDerivatives.Cnp = RollRateDerivatives.Cnp;

% Pitch rate derivatives
PitchRateDerivatives = obj.CalculatePitchRateDerivatives(imp,aero);
obj.StabilityDerivatives.CDq = PitchRateDerivatives.CDq;
obj.StabilityDerivatives.CLq = PitchRateDerivatives.CLq;
obj.StabilityDerivatives.Cmq = PitchRateDerivatives.Cmq;

% Yaw rate derivatives
YawRateDerivatives = obj.CalculateYawRateDerivatives(imp,aero,Cybeta_vt);
obj.StabilityDerivatives.Cyr = YawRateDerivatives.Cyr;
obj.StabilityDerivatives.Clr = YawRateDerivatives.Clr;
obj.StabilityDerivatives.Cnr = YawRateDerivatives.Cnr;

% Store derivatives in results
obj.Results.StabilityDerivatives = obj.StabilityDerivatives;

% Save derivatives as mat file for FMT
AERODATA = obj.StabilityDerivatives;
AERODATA.S = MainWing.Area;
AERODATA.c = MainWing.Area/MainWing.Span;
AERODATA.b = MainWing.Span;
save('AERODATA.mat','AERODATA') ;

%% Estimate the CONTROL DERIVATIVES                                                   
% Aileron derivatives
AileronDerivatives = obj.CalculateAileronControlDerivatives(imp,aero);
obj.ControlDerivatives.Cyaileron = AileronDerivatives.Cy_aileron;
obj.ControlDerivatives.Claileron = AileronDerivatives.Cl_aileron;
obj.ControlDerivatives.Cnaileron = AileronDerivatives.Cn_aileron;

% Elevator derivatives
if ~isempty(HTail)
    ElevatorDerivatives = obj.CalculateElevatorControlDerivatives(imp,aero);
    obj.ControlDerivatives.CDelevator = ElevatorDerivatives.CDelevator;
    obj.ControlDerivatives.CLelevator = ElevatorDerivatives.CLelevator;
    obj.ControlDerivatives.Cmelevator = ElevatorDerivatives.Cm_elevator;
end

% Rudder derivatives
if ~isempty(VTail)
RudderDerivatives = obj.CalculateRudderControlDerivatives(imp,aero);
obj.ControlDerivatives.Cyrudder = RudderDerivatives.Cyrudder;
obj.ControlDerivatives.Clrudder = RudderDerivatives.Clrudder;
obj.ControlDerivatives.Cnrudder = RudderDerivatives.Cnrudder;
end

% Store in results
obj.Results.ControlDerivatives = obj.ControlDerivatives;
obj.Results.Other.imp = imp;
obj.Results.Other.aero = aero;

run@AnalysisModule(obj)
end
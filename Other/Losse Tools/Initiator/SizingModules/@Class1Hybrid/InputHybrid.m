function [a,p,m,const,s,f,MA_in] = InputHybrid(obj)

% Input parameters for the hybrid wing thrust loading function

% Aircraft characteristics
a.AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;             % Wing aspect ratio [-]
wing = obj.Aircraft.findPart('MainWing');
fuselage = obj.Aircraft.findPart('Fuselage');
try 
    eqWing = wing.equivalentWing;
    a.Lambda = eqWing.Sweep(0.5);                                                           % Half-chord sweep angle of wing [deg]
    a.TR = eqWing.Taper;                                     % Taper ratio of wing [-]
    a.tc = wing.Sections(1).TcRatio;                                   % Thickness-to-chord ratio of root section [-]
    a.span = wing.Span;
catch
    a.Lambda = 28;
    a.TR = 0.3;
    a.tc = 0.14;                                   % Thickness-to-chord ratio of root section [-]
end

a.nUlt = obj.Controller.getSetting('MaxLoadFactor')*1.5;                               % Ultimate load factor [-]

% Zero-lift drag coefficient
 % CD0 in clean configuration (i.e. flaps retracted) [-]
a.CD0_clean =obj.InputData.CDmin + ... possible discrepancy as CDmin is not necessarily @ CL=0 (first run it is - from empirical relation)
    obj.InputData.CD0increment_Compressibility;          % Cruise zero-lift drag coefficient [-]
a.dCD0_TO = obj.InputData.CD0increment_TakeOffFlaps;                              % CD0 increase due to flaps in TO position [-]
a.dCD0_L = obj.InputData.CD0increment_LandingFlaps;                               % CD0 increase due to flaps in landing position [-]
a.dCD0_LG = obj.InputData.CD0increment_LandingGear;                              % CD0 increase due to extended landing gear[-]

% Minimum-drag lift coefficient (for two-term polar)
a.CL_minD_clean = obj.InputData.CDmin;                         % Lift coefficient corresponding to minimum drag (CD0) in clean configuration [-]
a.dCL_minD_TO = 0;                              % Change in minimum-drag lift coefficient with TO flaps [-]
a.dCL_minD_L = 0;                               % Change in minimum-drag lift coefficient with landing flaps [-]

% Oswald factor
a.e_clean = obj.InputData.SpanEfficiency;                               % Oswald factor in clean configuration [-]
a.de_TO = obj.InputData.SpanEfficiencyIncrement_TakeOffFlaps;                                 % Oswald factor increase due to flaps in TO position [-]
a.de_L = obj.InputData.SpanEfficiencyIncrement_LandingFlaps;                                 % Oswald factor increase due to flaps in landing position [-]

% Maximum lift coefficient
a.CLmax_clean = obj.InputData.CLmaxClean;                            % CLmax in clean configuration [-]
a.dCLmax_TO = obj.InputData.CLmaxTakeOff - obj.InputData.CLmaxClean;                             % CLmax increase due to flaps in TO position [-]
a.dCLmax_L = obj.InputData.CLmaxLanding - obj.InputData.CLmaxClean;                              % CLmax increase due to flaps in landing position [-]

%wing with simple flap DeltaCLmax = 0.9
a.simpleDeltaFlap = 0.9;

%% Propulsion System

% General propulsion system characteristics
p.config = obj.Aircraft.ConfigurationParameters.HybridConfiguration; % Powertrain architecture ('conventional', 'turboelectric', 'serial',
                                                %   'parallel', 'PTE', 'SPPH', 'e-1', 'e-2', or 'dual-e')
p.AeroPropModel = obj.Controller.getSetting('AeroPropModel');                        % Aero-propulsive interaction model: 'none','LEDP','OTW','BLI','LLM','BLIandLLM'                                                
p.geom.b_dp = obj.Aircraft.ConfigurationParameters.DistributedSpanFrac;   % Fraction of wing span occupied by DP system [-]

p.geom.dy = obj.Controller.getSetting('DistPropSpacingFraction');                                    % Spacing between adjacent DP propulsors, as fraction of propulsor diameter [-]

p.DP = obj.Controller.getSetting('AeroPropEffectPropulsionSystem');                                       % Which distributed PS has an effect on wing performance? (1 = primary, 2 = secondary, 0 = none), for conventional wingmounted, not distributed use none?
p.geom.xp = obj.Aircraft.ConfigurationParameters.DistributedChordFrac; % Axial position of propellers as a fraction of chord
                                                % 0 < xp < 1: OTW
                                                % xp > 1: pusher
                                                % xp = Inf: No effect of prop on wing
   
% Primary propulsion system characteristics
%non electro engines
p.N1 = obj.InputData.EngineCount; % Number of chains [-]                                      	
if p.N1 == 1
    p.N1 = 2;
    warning('Number of primary chains increased from 1 to 2, bug in WingThrustLoading still esists')
end
%mainEngineSpace depends on type of main
%turboprop =-> diameter of prop
try
    if strcmpi(obj.InputData.nonElectEngines{1}.Type,'turboprop')|| strcmpi(obj.InputData.nonElectEngines{1}.Type,'ductedfan')
        mainEngineSpace = obj.InputData.nonElectEngines{1}.FanDiameter;
        rpmMain = obj.InputData.nonElectEngines{1}.Fan.RPM;
    elseif strcmpi(obj.InputData.nonElectEngines{1}.Type,'turbogen')
        mainEngineSpace = obj.InputData.nonElectEngines{1}.Diameter;
        rpmMain = 0;
    else
        mainEngineSpace = obj.InputData.nonElectEngines{1}.Nacelle.Diameter;
        rpmMain = 0;
    end
catch
    if strcmpi(obj.InputData.nonElectEngines{1}.Type,'turboprop')|| strcmpi(obj.InputData.nonElectEngines{1}.Type,'ductedfan')
        mainEngineSpace = 4;
        rpmMain = obj.InputData.nonElectEngines{1}.Fan.RPM;
    elseif strcmpi(obj.InputData.nonElectEngines{1}.Type,'turbogen')
        mainEngineSpace = 1.5;
        rpmMain = 0;
    else
        mainEngineSpace = 3.5;
        rpmMain = 0;
        a.span = 33;        
    end
end
%initialize (no geometry yet!)
if isempty(mainEngineSpace)
    p.geom.b_conv = 0.25; %~4.5 m on 36 m span
    if strcmpi(obj.InputData.nonElectEngines{1}.Type,'turboprop')|| strcmpi(obj.InputData.nonElectEngines{1}.Type,'ductedfan')
        mainEngineSpace = 4;
        rpmMain = obj.InputData.nonElectEngines{1}.Fan.RPM;
    elseif strcmpi(obj.InputData.nonElectEngines{1}.Type,'turbogen')
        mainEngineSpace = 1.5;
        rpmMain = 0;
    else
        mainEngineSpace = 3.5;
        rpmMain = 0;
    end
else
    p.geom.b_conv = p.N1*mainEngineSpace/a.span;                         % Fraction of wing span occupied by ALL propulsors of the non-DP propulsion system, N*D/b [-]
end

% Secondary propulsion system characteristics, if present
p.N2 = nnz(cellfun(@(en) ~isempty(strfind(en.Type,'Electro')),obj.InputData.Engines)); % Number of chains [-]
electroEngines = obj.InputData.Engines(cellfun(@(en) ~isempty(strfind(en.Type,'Electro')),obj.InputData.Engines));
if ~isempty(electroEngines)
    try
            dp_dia = electroEngines{1}.Fan.Diameter;
    catch
            dp_dia = 1;
    end
    rpmDP = electroEngines{1}.Fan.RPM;
    spanFracLastProp = 0;
    for idx = 1:length(electroEngines)
        spanFracs = electroEngines{idx}.LocationFracs;
        if spanFracs(2) > spanFracLastProp
            spanFracLastProp = spanFracs(2);    
        end
    end
end
if isempty(electroEngines)
    dp_dia = 0;
    rpmDP = 0;
    spanFracLastProp = obj.InputData.nonElectEngines{1}.LocationFracs(2);
elseif isempty(dp_dia) 
    dp_dia = 1;
    rpmDP = electroEngines{1}.Fan.RPM;
end

try
    p.geom.ARf = fuselage.Length/fuselage.Diameter;                        % BLI: Fuselage aspect ratio L_fus/D_fus [-]
    p.geom.bRatio = fuselage.Diameter/wing.Span;                           % BLI: Ratio between fuselage diameter and wing span [-]
catch
    p.geom.ARf = 9;                                % BLI: Fuselage aspect ratio L_fus/D_fus [-]
    p.geom.bRatio = 0.1;                            % BLI: Ratio between fuselage diameter and wing span [-]    elseif strcmpi(obj.InputData.nonElectEngines{1}.Type,'turbogen')    
end
if isempty(p.geom.ARf)
    p.geom.ARf = 9;                                % BLI: Fuselage aspect ratio L_fus/D_fus [-]
    p.geom.bRatio = 0.1;                            % BLI: Ratio between fuselage diameter and wing span [-]    elseif strcmpi(obj.InputData.nonElectEngines{1}.Type,'turbogen')    
end

p.geom.L1 = 2.50;                               % BLI: Length of upstream tailcone segment, as a fraction of Dfus [-]
p.geom.L2 = 0.25;                               % BLI: Length of cylindrical part of tailcone, as a fraction of Dfus [-]
p.geom.L3 = 0.25;                               % BLI: Length of downstream tailcone segment, as a fraction of Dfus [-]
p.geom.Dcyl = 0.1;                              % BLI: Diameter of cylindrical part of tailcone, as a fraction of Dfus [-]
p.geom.Re = 1e8;                                % BLI: Fuselage length & FS velocity based Reynolds number [-] NB: treated as geometry because 
                                                %       fuselage length is not known! Select typical order of magnitude.
                                                
p.geom.fn_SM = 'LLM_SurrModel_4thOrder_33k_new.mat';% LLM: Path & filename of .mat file containing LLM surrogate model coefficients
                                                %       obtained from ProcessLiftingLineData.m
%update voor elke wingpropdelta                                                                                               
p.geom.nXd_main = mainEngineSpace*rpmMain/60; % Main props advance ratio, V_inf/ (D_main *n_main) [-]// nXd = (D_main *n_main)
p.geom.nXd_dp = dp_dia*rpmDP/60;     % DP props advance ratio, V_inf/D_dp/n_dp [-]
%these are calculated!
% p.geom.J_conv = 1.0;                            % LLM: Advance ratio of non-DP propulsors [-]                  
% p.geom.J_dp = 1.0;                              % LLM: Advance ratio of DP propulsors [-]
%

%bfree span frac
dypdp_b = 0.05 * (1/(0.05+0.95*p.N2))*p.geom.b_dp;
b_free_overb = (0.5 - 0.05 - 0.025 - p.geom.b_conv/p.N1) - dypdp_b;

p.geom.dy_tip = 0.5*(1-spanFracLastProp)/b_free_overb;                           % LLM: dy_tip / b_free [-], where dy_tip is distance between wing tip
                                                %       and most outboard DP propsulor, and b_free is
                                                %       the avaiable space for DP propulsors
                        
                                                
% Efficiencies
eta = obj.Aircraft.PerformanceParameters.Eta; 
p.eta_EM1 = eta.EM1;                              % Conversion efficiency of (electro-) generators
p.eta_EM2 = eta.EM2;                              % Conversion efficiency of electromotors
p.eta_PM = eta.PM;                                % Conversion efficiency of PMAD
p.eta_GB = eta.GB;                                % Transmission efficiency of gearboxes
p.eta_GT = eta.GT;                                % Conversion (thermal) efficiency of gas turbine

p.SE.bat = obj.Controller.getSetting('BatteryEnergyDensity')*3600/obj.Controller.getSetting('GTpowerDensity');                            % Battery specific energy [J/kg] 
p.SE.f = 9.80665*obj.Controller.getSetting('FuelHg')*1000;                                % Fuel specific energy [J/kg]
p.SP.EM = obj.Controller.getSetting('ElectroMotorPowerDensity')/obj.Controller.getSetting('GTpowerDensity');                            % Electrical machine specific power [W/kg] divide by technology scenario
if obj.Controller.getSetting('GTpowerDensity') ~= 1
    p.SP.EM = p.SP.EM - 2000; %get to correct technology scenario
end
p.SP.bat = obj.Controller.getSetting('BatteryPowerDensity')/obj.Controller.getSetting('GTpowerDensity');                                 % Battery pack specific power [W/kg]
p.minSOC = obj.Controller.getSetting('BatteryMinimumStateOfCharge');                                 % Minimum battery SOC (maximum discharge) of batteries, as fraction of total battery capacity [-]

% Cruise
if ~isempty(obj.Controller.getSetting('CruiseSettings'))
    powertrainSettings = obj.Controller.getSetting('CruiseSettings');
    p.cr.etap1 = powertrainSettings(1);                              % Primary propulsors' propulsive efficiency in cruise (of ISOLATED propulsors) [-]
    p.cr.etap2 = powertrainSettings(2);                              % Secondary propulsors' propulsive efficiency in cruise (of ISOLATED propulsors) [-]
    p.cr.Gamma = powertrainSettings(3);                                 % Thrust vectoring in cruise [deg]
end

% Landing
if ~isempty(obj.Controller.getSetting('LandingSettings'))
    powertrainSettings = obj.Controller.getSetting('LandingSettings');
    p.L.etap1 = powertrainSettings(1);                               % Primary propulsors' propulsive efficiency in landing conditions (of ISOLATED propulsors) [-]
    p.L.etap2 = powertrainSettings(2);                               % Secondary propulsors' propulsive efficiency in landing conditions (of ISOLATED propulsors) [-]
    p.L.Gamma = powertrainSettings(3);                                  % Thrust vectoring in landing configuration [deg]
end

% Take off
if ~isempty(obj.Controller.getSetting('TakeoffSettings'))
    powertrainSettings = obj.Controller.getSetting('TakeoffSettings');
    p.TO.etap1 = powertrainSettings(1);                              % Primary propulsors' propulsive efficiency in TO conditions (of ISOLATED propulsors) [-]
    p.TO.etap2 = powertrainSettings(2);                              % Secondary propulsors' propulsive efficiency in TO conditions (of ISOLATED propulsors) [-]
    p.TO.Gamma = powertrainSettings(3);                                 % Thrust vectoring in TO configuration [deg]
end

if ~isempty(obj.Controller.getSetting('ClimbSettings'))
    powertrainSettings = obj.Controller.getSetting('ClimbSettings');
    p.cl.etap1 = powertrainSettings(1);                              % Primary propulsors' propulsive efficiency in climb (of ISOLATED propulsors) [-]
    p.cl.etap2 = powertrainSettings(2);                              % Secondary propulsors' propulsive efficiency in climb (of ISOLATED propulsors) [-]
    p.cl.Gamma = powertrainSettings(3);                                 % Thrust vectoring in climb [deg]
end

% OEI Balked landing
if ~isempty(obj.Controller.getSetting('BalkedLandingSettings'))
    powertrainSettings = obj.Controller.getSetting('BalkedLandingSettings');
    p.bL.etap1 = powertrainSettings(1);                               % Primary propulsors' propulsive efficiency in balked landing conditions (of ISOLATED propulsors) [-]
    p.bL.etap2 = powertrainSettings(2);                               % Secondary propulsors' propulsive efficiency in balked landing conditions (of ISOLATED propulsors) [-]
    p.bL.Gamma = powertrainSettings(3);                                 % Thrust vectoring in balked landing configuration [deg]
end

% OEI ceiling
if ~isempty(obj.Controller.getSetting('OEICeilingSettings'))
    powertrainSettings = obj.Controller.getSetting('OEICeilingSettings');
    p.cI.etap1 = powertrainSettings(1);                               % Primary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.cI.etap2 = powertrainSettings(2);                               % Secondary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.cI.Gamma = powertrainSettings(3);                                 % Thrust vectoring in ceiling (OEI) configuration [deg]
end

% OEI second segment climb
if ~isempty(obj.Controller.getSetting('OEISecondSegmentSettings'))
    powertrainSettings = obj.Controller.getSetting('OEISecondSegmentSettings');
    p.ss.etap1 = powertrainSettings(1);                              % Primary propulsors' propulsive efficiency in second-segment climb (OEI) conditions (of ISOLATED propulsors) [-]
    p.ss.etap2 = powertrainSettings(2);                              % Secondary propulsors' propulsive efficiency in second-segment climb (OEI) conditions (of ISOLATED propulsors) [-]
    p.ss.Gamma = powertrainSettings(3);                                 % Thrust vectoring in second-segment climb (OEI) configuration [deg]
end

% AEO ceiling
if ~isempty(obj.Controller.getSetting('AEOCeilingSettings'))
    powertrainSettings = obj.Controller.getSetting('AEOCeilingSettings');
    p.ce.etap1 = powertrainSettings(1);                              % Primary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.ce.etap2 = powertrainSettings(2);                              % Secondary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.ce.Gamma = powertrainSettings(3);                                 % Thrust vectoring in ceiling (OEI) configuration [deg]
end

% Specified performance: ROC @ SL, AEO
if ~isempty(obj.Controller.getSetting('ROC_AEOSettings'))
    powertrainSettings = obj.Controller.getSetting('ROC_AEOSettings');
    p.rocAEO.etap1 = powertrainSettings(1);                          % Primary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.rocAEO.etap2 = powertrainSettings(2);                          % Secondary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.rocAEO.Gamma = powertrainSettings(3);                             % Thrust vectoring in ceiling (OEI) configuration [deg]
end

% Specified performance: ROC @ SL, OEI
if ~isempty(obj.Controller.getSetting('ROC_OEISettings'))
    powertrainSettings = obj.Controller.getSetting('ROC_OEISettings');
    p.rocOEI.etap1 = powertrainSettings(1);                          % Primary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.rocOEI.etap2 = powertrainSettings(2);                          % Secondary propulsors' propulsive efficiency in ceiling (OEI) conditions (of ISOLATED propulsors) [-]
    p.rocOEI.Gamma = powertrainSettings(3);                             % Thrust vectoring in ceiling (OEI) configuration [deg]
end

% OEI climb gradient at take-off initial
if ~isempty(obj.Controller.getSetting('Initial_OEI_Gradient_Settings'))
    powertrainSettings = obj.Controller.getSetting('Initial_OEI_Gradient_Settings');
    p.ToClEx.etap1 = powertrainSettings(1);                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
    p.ToClEx.etap2 = powertrainSettings(2);                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
    p.ToClEx.Gamma = powertrainSettings(3);                             % Thrust vectoring [deg]
end
% OEI climb gradient at take-off transition
if ~isempty(obj.Controller.getSetting('Transition_OEI_Gradient_Settings'))
    powertrainSettings = obj.Controller.getSetting('Transition_OEI_Gradient_Settings');
    p.ToClRe.etap1 = powertrainSettings(1);                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
    p.ToClRe.etap2 = powertrainSettings(2);                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
    p.ToClRe.Gamma = powertrainSettings(3);                             % Thrust vectoring [deg]
end

% % En-route OEI climb gradient 
% if ~isempty(obj.Controller.getSetting('EnRoute_OEI_Gradient_Settings'))
%     powertrainSettings = obj.Controller.getSetting('EnRoute_OEI_Gradient_Settings');
%     p.erOEI.etap1 = powertrainSettings(1);                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
%     p.erOEI.etap2 = powertrainSettings(2);                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
%     p.erOEI.Gamma = powertrainSettings(3);                              % Thrust vectoring [deg]]
% end

%CS23 constraints
%{
% AEO balked landing (CS23/type-4: ASTM F3179M-18 - 20.3)
p.bLAEO.etap1 = 0.70;                            % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.bLAEO.etap2 = 0.70;                            % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.bLAEO.Gamma = 0;                              % Thrust vectoring [deg]

% AEO climb gradient at take-off (CS23/type-4: ASTM F3179M-18 - 13.3)
p.ToClAEO.etap1 = 0.70;                          % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClAEO.etap2 = 0.70;                          % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClAEO.Gamma = 0;                            % Thrust vectoring [deg]

% OEI climb gradient at take-off, LG extended (CS23/type-4: ASTM F3179M-18 - 15.3.1)
p.ToClEx.etap1 = 0.65;                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClEx.etap2 = 0.65;                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClEx.Gamma = 0;                             % Thrust vectoring [deg]

% OEI climb gradient at take-off, LG retracted (CS23/type-4: ASTM F3179M-18 - 15.3.2)
p.ToClRe.etap1 = 0.65;                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClRe.etap2 = 0.65;                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.ToClRe.Gamma = 0;                             % Thrust vectoring [deg]

% En-route OEI climb gradient (CS23/type-4: ASTM F3179M-18 - 15.3.3)
p.erOEI.etap1 = 0.65;                           % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.erOEI.etap2 = 0.65;                           % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.erOEI.Gamma = 0;                              % Thrust vectoring [deg]]

% Discontinued approach (CS23/type-4: ASTM F3179M-18 - 15.3.4)
p.da.etap1 = 0.70;                              % Primary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.da.etap2 = 0.70;                              % Secondary propulsors' propulsive efficiency (of ISOLATED propulsors) [-]
p.da.Gamma = 0;                                 % Thrust vectoring [deg]
%}

% Mission/operational requirements
if isfield(obj.Aircraft.Requirements, 'ApproachSpeed') && isfield(obj.Aircraft.Requirements, 'LandingDistance')
    Vapproach1 = obj.Aircraft.Requirements.ApproachSpeed;
    LandingDistance_feet = m2ft(obj.Aircraft.Requirements.LandingDistance);
    Vapproach2 = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
    %critical
    Vapproach = min([Vapproach1, Vapproach2]);
elseif isfield(obj.Aircraft.Requirements, 'ApproachSpeed')
    Vapproach = obj.Aircraft.Requirements.ApproachSpeed;
elseif isfield(obj.Aircraft.Requirements, 'LandingDistance')
    % Methods used in this function are from Roskam (p1, Ch.3)
    LandingDistance_feet = m2ft(obj.Aircraft.Requirements.LandingDistance);
    Vapproach = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
else
    error('No approach speed or landing distance requirement');
end
    
% Cruise 
m.cr.h = obj.Aircraft.Requirements.Altitude;                % Cruise altitude [m]
m.cr.M = obj.Aircraft.Requirements.CruiseMach;              % Cruise Mach number [-]
m.cr.f = obj.InputData.CruiseReqMTOM;                       % Cruise weight fraction W/MTOW [-]
powertrainSettings = obj.Controller.getSetting('missionCruiseSettings');
m.cr.xi = powertrainSettings(1);                        % Cruise throttle setting P/P_max [-]
m.cr.phi = powertrainSettings(2);                     	% Cruise supplied power ratio [-]
m.cr.Phi = powertrainSettings(3);                                         % Cruise shaft power ratio [-]

% Landing
m.L.h = obj.InputData.TakeOffATM.Altitude;                  % Landing altitude [m]
m.L.f = obj.Controller.getSetting('MaxLandingMassRatio');   % Landing weight fraction W/MTOW [-]
m.L.vApp = 1.23;                                            % Stall margin during approach/landing, vApp/vs [-] (see Patterson 2017)
m.L.vs = Vapproach/m.L.vApp;           % Stall speed requirement in landing conditions [m/s]
m.L.vAppIso = 1.05;                                         % Stall margin of isolated wing during approach/landing, vApp/vsIso [-]
powertrainSettings = obj.Controller.getSetting('missionLandingSettings');
m.L.xi = powertrainSettings(1);                                % Landing throttle setting P/P_max [-] (you want to land a max throttle, that you don't is later considered)
m.L.phi = powertrainSettings(2);%cnt.phi.landing;                              % Landing supplied power ratio [-]
m.L.Phi = powertrainSettings(3);                                          % Landing shaft power ratio [-]

% Take off
m.TO.h = obj.InputData.TakeOffATM.Altitude;                 % TO altitude [m]
m.TO.f = 1.0;                                               % TO weight fraction W/MTOW [-]
m.TO.s = obj.Requirements.TakeOffDistance;                  % TO runway length [m]
m.TO.vMargin = 1.2;                             % Take-off speed stall margin [-]
powertrainSettings = obj.Controller.getSetting('missionTakeoffSettings');
m.TO.xi = powertrainSettings(1);                               % TO throttle setting P/P_max [-]
m.TO.phi = powertrainSettings(2);                             % TO supplied power ratio [-]
m.TO.Phi = powertrainSettings(3);                                         % TO shaft power ratio [-]

% OEI Balked landing (CS25.121d)
m.bL.h = m.TO.h;                                % Altitude [m]
m.bL.G = obj.Requirements.ClimbGrad_BalkedLanding_OEI;      % OEI balked landing climb gradient [-]
m.bL.f = obj.Controller.getSetting('MaxLandingMassRatio');  % Max landing weight (MLW) as a fraction of MTOW [-]
m.bL.vMargin = 1.4;                                     % Stall margin in balked-landing conditions
powertrainSettings = obj.Controller.getSetting('missionBalkedLandingSettings');
m.bL.xi = powertrainSettings(1);                                    % Max continuous thrust setting, used in balked landing [-]
m.bL.phi = powertrainSettings(2);                                  % Balked landing supplied power ratio [-]
m.bL.Phi = powertrainSettings(3);                                         % Balked landing shaft power ratio [-]

% OEI ceiling
m.cI.h = obj.Requirements.OEICeiling.ATM.Altitude;          % OEI ceiling [m]
m.cI.f = 0.98;                                              % OEI-ceiling weight fraction W/MTOW [-]
m.cI.c = 0.508;                                             % Ceiling climb rate [m/s] (also used for cruise ceiling and cruise speed!)
m.cI.vMargin = 1.25;                                        % Stall margin in OEI-ceiling conditions (also used for cruise ceiling) CHECK!
powertrainSettings = obj.Controller.getSetting('missionOEICeilingSettings');
m.cI.xi = powertrainSettings(1);                                   % Max continuous thrust setting, used in OEI-ceiling [-]
m.cI.phi = powertrainSettings(2);                                 % OEI-ceiling supplied power ratio [-]
m.cI.Phi = powertrainSettings(3);                                         % OEI-ceiling shaft power ratio [-]

%OEI initial climb gradient (CS25.111c)
m.ToClEx.h = m.TO.h;                                % Altitude [m]
m.ToClEx.G = obj.Requirements.ClimbGrad_Init_OEI ; % OEI second-segment climb gradient [-] (CS25.121b: 2-engines: 2.4%, 3-engines: 2.7%, 4-engines: 3.0%)
m.ToClEx.f = 1;                                     % S.s.c. weight fraction W/MTOW [-]
m.ToClEx.vMargin = 1.2;                             % Stall margin in s.s.c. conditions
powertrainSettings = obj.Controller.getSetting('missionOEIInitialSettings');
m.ToClEx.xi = powertrainSettings(1);                                    % S.s.c. throttle setting P/P_max [-] (see note at end)
m.ToClEx.phi = powertrainSettings(2);                                   % S.s.c. supplied power ratio [-]
m.ToClEx.Phi = powertrainSettings(3);                                   % S.s.c. shaft power ratio [-]

% OEI transition (CS25.121a)
m.ToClRe.h = m.TO.h;                                % Altitude [m]
m.ToClRe.G = obj.Requirements.ClimbGrad_Trans_OEI ;      % OEI balked landing climb gradient [-]
m.ToClRe.f = 1;  % Max landing weight (MLW) as a fraction of MTOW [-]
m.ToClRe.vMargin = 1.2;                                     % Stall margin in balked-landing conditions
powertrainSettings = obj.Controller.getSetting('missionOEITransitionSettings');
m.ToClRe.xi = powertrainSettings(1);                                    % Max continuous thrust setting, used in balked landing [-]
m.ToClRe.phi = powertrainSettings(2);                                  % Balked landing supplied power ratio [-]
m.ToClRe.Phi = powertrainSettings(3);                                         % Balked landing shaft power ratio [-]

% % OEI en-route (CS25.121c)
% m.erOEI.h = obj.Aircraft.Requirements.Altitude;                                % Altitude [m]
% m.erOEI.G = obj.Requirements.ClimbGrad_EnRoute_OEI ;      % OEI balked landing climb gradient [-]
% m.erOEI.f = 0.98;  % Max landing weight (MLW) as a fraction of MTOW [-]
% m.erOEI.vMargin = 1.25;                                     % Stall margin in balked-landing conditions
% m.erOEI.xi = cnt.thr.oei;                                    % Max continuous thrust setting, used in balked landing [-]
% m.erOEI.phi = 0;                                  % Balked landing supplied power ratio [-]
% m.erOEI.Phi = 1.0;                                         % Balked landing shaft power ratio [-]

% %% TODO start of climb?
% m.cl.h = m.TO.h;                                     % Initial altitude for start-of-climb constraint [m]
% m.cl.f = 1;                                     % Start-of-climb weight fraction W/MTOW [-]
% m.cl.v = obj.Aircraft.Requirements.ClimbStartVel;                                   % Velocity at start-of-climb (shoud be equal to V2 obtained from TO constraint) [m/s]
% m.cl.G = obj.Aircraft.Requirements.ClimbStartGradient;                                   % Start-of-climb climb gradient [-] (TBD)
% m.cl.dVdt = obj.Aircraft.Requirements.ClimbStartAccel;                                % Start-of-climb acceleration [m/s2]
% m.cl.xi = max(cnt.thr.climb(x));                         % Climb thrust setting P/P_max [-]
% m.cl.phi = max(cnt.phi.climb(x));                       % Climb supplied power ratio [-]
% m.cl.Phi = 1.0;                                         % Climb shaft power ratio [-]

% OEI second segment climb (CS25.121b)
m.ss.h = m.TO.h;                                % Altitude [m]
m.ss.G = obj.Requirements.ClimbGrad_SecSegm_OEI ; % OEI second-segment climb gradient [-] (CS25.121b: 2-engines: 2.4%, 3-engines: 2.7%, 4-engines: 3.0%)
m.ss.f = 1;                                     % S.s.c. weight fraction W/MTOW [-]
m.ss.vMargin = 1.2;                             % Stall margin in s.s.c. conditions
powertrainSettings = obj.Controller.getSetting('missionOEISecondSegmentSettings');
m.ss.xi = powertrainSettings(1);                                    % S.s.c. throttle setting P/P_max [-] (see note at end)
m.ss.phi = powertrainSettings(2);                                   % S.s.c. supplied power ratio [-]
m.ss.Phi = powertrainSettings(3);                                   % S.s.c. shaft power ratio [-]

% % Specified performace: AEO service ceiling 
% m.ce.h = obj.InputData.h_ceil;                                  % AEO ceiling [m]
% m.ce.f = 0.98;                                  % AEO ceiling weight fraction W/MTOW [-]
% m.ce.c = obj.Requirements.ServiceCeiling.ClimbRate;                                 % Ceiling climb rate [m/s] 
% m.ce.vMargin = 1.2;                             % Stall margin in AEO-ceiling conditions
% m.ce.xi = max(cnt.thr.climb(x));               % AEO-ceiling throttle setting P/P_max [-] 
% m.ce.phi = 0;                                   % AEO-ceiling supplied power ratio [-]
% m.ce.Phi = 0;                                   % AEO-ceiling shaft power ratio [-]

% Specified performance: ROC @ SL, AEO
% time to climb requirement
% Calculates the required T/W ratio for a given W/S ratio and time-to-climb
% requirement.
% 
% Methods used in this function are from Roskam (p1, Ch.3) 
%converted to sea level (same as for turbofan constraints in wing thrust loading)
Time     = obj.Requirements.TimeToClimb.Time; 
Altitude = obj.Requirements.TimeToClimb.Altitude;
h_ceil = obj.InputData.h_ceil;
RC0   = h_ceil / Time * log((1 - Altitude / h_ceil)^(-1));
m.rocAEO.h = m.TO.h;                                 % Altitude [m]
m.rocAEO.f = 1;                                 % AEO ceiling weight fraction W/MTOW [-]
m.rocAEO.c = RC0;                                 % Climb rate [m/s] 
m.rocAEO.vMargin = 1.2;                         % Stall margin 
powertrainSettings = obj.Controller.getSetting('missionROC_AEOSettings');
m.rocAEO.xi =  powertrainSettings(1);                         % Climb throttle setting P/P_max [-]
m.rocAEO.phi = powertrainSettings(2);                       % Climb supplied power ratio [-]
m.rocAEO.Phi = powertrainSettings(3);                               % AEO-ceiling shaft power ratio [-]

% % Specified performance: ROC @ SL, OEI
% m.rocOEI.h = 0;                                 % Altitude [m]
% m.rocOEI.f = 1;                                 % OEI ceiling weight fraction W/MTOW [-]
% m.rocOEI.c = 2;                                 % Ceiling climb rate [m/s] 
% m.rocOEI.vMargin = 1.2;                         % Stall margin 
% m.rocOEI.xi = cnt.thr.oei;                             % OEI-ceiling throttle setting P/P_max [-] 
% m.rocOEI.phi = cnt.phi.oei;                               % OEI-ceiling supplied power ratio [-]
% m.rocOEI.Phi = 0;                               % OEI-ceiling shaft power ratio [-]

%% time to climb?

% Constants
const.g = obj.InputData.SeaATM.Gravity;                                     % Gravity acceleration [m/s2]
const.rho_SL = obj.InputData.SeaATM.Density;        % Sea-level density [kg/m3]
const.T_SL = obj.InputData.SeaATM.Temperature;     	% Sea-level temperature [K]
const.p_SL = obj.InputData.SeaATM.Pressure;                                % Sea-level pressure [Pa]

%% Mission Analysis input
%some parts are mission dependent and will be set before mission analysis
%hybrid
MA_in.h_Loiter = ft2m(obj.Controller.getSetting('AltitudeLoiter'));                           % Loiter altitude [m]
MA_in.t_Loiter = obj.Controller.Aircraft.Requirements.LoiterTime;                            % Loiter time [min]. Set to zero to exclude loiter
MA_in.R_div = obj.Aircraft.Requirements.DivRange*1000;                           % Diversion range [m]. Set to zero to exclude diversion
MA_in.h_div = obj.Controller.getSetting('MissionDiversionAltitude');                             % Diversion altitude [m]
MA_in.M_div = obj.Controller.getSetting('MissionDiversionMach');                           % Diversion cruise Mach number [-]

if isfield(obj.ModuleInput,'WeightResults')
    FFtot = obj.ModuleInput.WeightResults.HarmonicMission.FFTotal;
    FFmiss = obj.ModuleInput.WeightResults.HarmonicMission.FFMission;
    if isfield(obj.ModuleInput.WeightResults.HarmonicMission,'DOH_tot')
        DOH_tot = obj.ModuleInput.WeightResults.HarmonicMission.DOH_tot;
        DOH_miss = obj.ModuleInput.WeightResults.HarmonicMission.DOH_miss;
    else
        DOH_tot = 0.0;
        DOH_miss = 0.0;
    end
else
    FFtot = 0.18;
    FFmiss = 0.16;
    DOH_tot = 0.0;
    DOH_miss = 0.0;
end
    
MA_in.FF_tot0 = FFtot;                         % Fuel fraction (excl. batteries, incl. diversion/loiter/reserves) of aircraft [-]. 
                                                % For fully electric configs, this value specifies the battery weight fraction W_bat/TOW instead.
MA_in.FF_miss0 = FFmiss;                          % Fuel fraction (excl. batteries, excl. diversion/loiter/reserves) of nominal mission [-]
                                                % For fully electric configs, this value specifies the battery weight fraction W_bat/TOW instead.
MA_in.DOH_tot0 = DOH_tot;                           % Degree-of-hybridization, Ebat/(Efuel + Ebat) of aircraft [-]
MA_in.DOH_miss0 = DOH_miss;                          % Degree-of-hybridization, Ebat/(Efuel + Ebat) of nominal mission [-]

% Mission analysis power control settings. Linear interpolation used 
% between [start of segment, end of segment]. For climb and descent, 
% interpolation is carried out versus altitude, and for cruise, versus 
% range flown.
% Climb (all parameters must be specified; SEP is computed)
powertrainSettings = obj.Controller.getSetting('missionAnalysisClimbSettings');

MA_in.cl.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.cl.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.cl.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Cruise (level flight is specified, so one DOF must be kept free)
powertrainSettings = obj.Controller.getSetting('missionAnalysisCruiseSettings');

MA_in.cr.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.cr.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.cr.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Descent (all parameters must be specified; SEP is computed)
powertrainSettings = obj.Controller.getSetting('missionAnalysisDescentSettings');

MA_in.de.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.de.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.de.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Diversion climb (all parameters must be specified; SEP is computed)
powertrainSettings = obj.Controller.getSetting('missionAnalysisDiversionClimbSettings');

MA_in.Dcl.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.Dcl.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.Dcl.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Diversion cruise (level flight is specified, so one DOF must be kept free)
powertrainSettings = obj.Controller.getSetting('missionAnalysisDiversionCruiseSettings');

MA_in.Dcr.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.Dcr.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.Dcr.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Diversion descent (all parameters must be specified; SEP is computed)
powertrainSettings = obj.Controller.getSetting('missionAnalysisDiversionDescentSettings');

MA_in.Dde.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.Dde.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.Dde.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Loiter (level flight is specified, so one DOF must be kept free)
powertrainSettings = obj.Controller.getSetting('missionAnalysisLoiterSettings');

MA_in.Loiter.xi = [powertrainSettings(1) powertrainSettings(2)];
MA_in.Loiter.phi = [powertrainSettings(3) powertrainSettings(4)];
MA_in.Loiter.Phi = [powertrainSettings(5) powertrainSettings(6)];

% Energy fractions (analogous to fuel fractions): amount of energy required
% for short mission phases, as a fraction of total on board energy. Landing
% + Taxi in assumed after diversion. Energy consumed during the missed
% approach between descent and diversion-climb is not considered.
MA_in.EF.TaxiOut = obj.Controller.getSetting('EnergyFractionTaxiOut');
MA_in.EF.TakeOff = obj.Controller.getSetting('EnergyFractionTakeOff');
MA_in.EF.Landing = obj.Controller.getSetting('EnergyFractionLanding');
MA_in.EF.TaxiIn = obj.Controller.getSetting('EnergyFractionTaxiIn');

% Supplied power ratio at which short mission segments are carried out
MA_in.EF.phiTaxiOut = obj.Controller.getSetting('ElectricTaxi');
MA_in.EF.phiTakeOff = obj.Controller.getSetting('suppliedPowerTakeOff');
MA_in.EF.phiLanding = obj.Controller.getSetting('suppliedPowerLanding');
MA_in.EF.phiTaxiIn = obj.Controller.getSetting('ElectricTaxi');

% Aerodynamic/propulsive properties: copy from constraint input. For cruise
% segment, the same properties as cruise are already selected. For
% remaining mission segments, select which constraint they should be taken
% from.
MA_in.GetProperties.cl = 'cr';
MA_in.GetProperties.de = 'cr';
MA_in.GetProperties.Dcl = 'cr';
MA_in.GetProperties.Dcr = 'cr';
MA_in.GetProperties.Dde = 'cr';
MA_in.GetProperties.Loiter = 'cr';

%% Program settings								
												
% Settings
                                               
% Design considerations
if strcmpi(obj.InputData.nonElectEngines{1}.Type,'turboprop')|| strcmpi(obj.InputData.nonElectEngines{1}.Type,'ductedfan')
    s.RefConfig = 'TP';                             % Is reference aircraft a turboprop 'TP' or turbofan 'TF'? Used for TOP and ref. AC GT weight estimation
else
    s.RefConfig = 'TF';                             % Is reference aircraft a turboprop 'TP' or turbofan 'TF'? Used for TOP and ref. AC GT weight estimation
end
s.SelDes = 'minWS';                            % Selected design condition ('minWS','minGT',... or 'manual')

% Sizing approach
s.UseMAControls = obj.Controller.getSetting('UseMAControls');                            % If = 1, the power-control parameters specified in the "m" structure are ignored,
                                                %   and the values obtained from the MA requirements are used instead. 
s.MAResize = 1;                                 % Re-size PT components for power requirements during MA loop? (1 = yes). 
s.ComputeEtap = obj.Controller.getSetting('ComputeEtap');                              % If set to 1, the prop. eff. of the DP-propulsors is computed using an anonymous function
                                                %   specified below. If not, the assumed etap values specified in the "p" structure are used.
s.ComputeEtaGt = obj.Controller.getSetting('ComputeEtaGt');                             % If set to 1, the thermal efficiency of the gas turbine will be computed as a function of throttle
                                                %   and Mach number as specified in the f structure. This is only applied for the MA, i.e. the fuel
                                                %   power-loading diagram is NOT corrected, but directly assumes p.eta_gt instead. p.eta_gt corresponds
                                                %   to the thermal efficiency at full throttle. The efficiency may be slightly higher at part-throttle.
% Manual selection of design point
s.xManual = 0.956;                               % Selected design wing-loading as a fraction of maximum wing-loading
s.yManual = 1.00;                               % Selected design power-loading as a fraction of component max WP at the WS specified by s.xManual.

% Convergence settings                                              
s.n = 100;                                      % Number of points sampled per constraint [-]
s.TWmax = 1.0;                                  % Maximum thrust loading evaluated [-]
s.WSmax = 10000;                                 % Maxumum wing loading evaluated [N/W]
s.WSmin = 100;                                    % Minimum wing loading evaluated for landing constraint [N/W]
s.WPmax = 0.3;                                  % Maximum power loading shown in diagram [N/W]
s.itermax = 250;                                % Maximum number of iterations [-]
s.errmax = 1e-4;                                % Convergence criterion
s.NWS = 300;                                    % Number of wing loading points to sample when computing design point
s.rf = 0.6;                                     % Relaxation factor for convergence, recommended values [0.1 - 1.0]. 
                                                %   Lower RF = slower, but generally more chance of convergence
s.dt.cl = 15;                                   % Time step in MA, climb phase [s]
s.dt.cr = 40;                                   % Time step in MA, cruise phase [s]
s.dt.de = 20;                                   % Time step in MA, descent phase [s]
s.dt.Dcl = 5;                                   % Time step in MA, diversion climb phase [s]
s.dt.Dcr = 30;                                  % Time step in MA, diversion cruise phase [s]
s.dt.Dde = 15;                                  % Time step in MA, diversion descent phase [s]
s.dt.Loiter = 30;                               % Time step in MA, loiter phase [s]

% Mission analysis
s.SFcl = 1;                                     % Used for adapting climb dM/dh profile. SF < 1 = more accel at start, SF > 1 = more climb at start
s.SFde = 1;                                     % Used for adapting descent dM/dh profile. SF < 1 = more accel at start, SF > 1 = more climb at start
cruiseMode = obj.Controller.getSetting('MissionCruiseScenario');
 if cruiseMode == 1
    s.CruiseMode = 1;                               % 1 = constant altitude cruise, 2 = constant LD cruise (approximately). 
                                                %   NB: cruise constaint perfromed at inital cruise altitude!
 elseif cruiseMode == 2 %cruise climb
     s.CruiseMode = 2;
 else %default constant altitude (3 is step climb, not implemented in this module)
     s.CruiseMode = 1;
 end
s.LoiterVelEvals = 5;                           % Number of velocities (integer, > 3) at which each point is evaluated during loiter to determine
                                                %   the optimum L/D. A polynomial of degree n-1 is fitted to the point obtained. 

% Presentation of results           
s.printMessages = 1;                            % If 1, progress is displayed. Set to 0 to remove messages in command window.
s.levelString = [];                             % String inserted at the start of each displayed message
s.options = 0;                                  % Plot figures etc. in subroutines (careful with loops, might lead to MANY figures!)
s.figStart = 350;                                % Number of first figure generated
s.plotWPWS = obj.Controller.getSetting('PlotWSWP');                                 % Plot WS-WP diagrams? 
s.plotMA = obj.Controller.getSetting('PlotMA');                                   % Plot mission analysis graphs? 
s.plotPowertrain = obj.Controller.getSetting('PlotPowertrain');                           % Plot powertrain diagrams? 

% Polar characteristics
s.Polar.Tc_conv = 0.0;                          % Tc of non-DP props, at which aero-propulsive model is evaluated
s.Polar.plot = obj.Controller.getSetting('PlotPolar');                               % Plot aerodynamic polar?
s.Polar.TcInterval = [0 2];                     % Thrust coeff. interval sampled when creating aero polar
s.Polar.MInterval = [0 0.9];                    % Mach number interval sampled when creating aero polar
s.Polar.CLisoInterval = [0.3 1.8];              % Airframe lift coeff. interval sampled when creating aero polar. Avoid extremely low/high values
s.Polar.N = 20;                                 % Number of N and Tc points sampled in polar
s.Polar.N_CLiso = 100;                          % Number of CL_iso points sampled in polar

% Landing constraint check characteristics
s.LandingCheck.plot = obj.Controller.getSetting('PlotLanding');                        % Plot detailed landing constraint? 
s.LandingCheck.CL_map = 1.5:0.3:3.3;            % Isolated wing CL values plotted  during landing constraint check [-]
s.LandingCheck.CD0_map = [0.04:0.02:0.1 ...     % CD0 values plotted during landing constraint check [-]
                       0.15:0.05:0.4 0.5:0.1:1];

% Power-control envelope characteristics
s.Env.plot = obj.Controller.getSetting('PlotPowerControl');                                 % Plot power-control envelope? 
s.Env.Nphi = 50;                                % Number of phi/Phi values sampled
s.Env.Nxi = 40;                                 % Number of xi values sampled
s.Env.Nh = 30;                                  % Number of altitudes sampled
s.Env.con = 'cr';                               % Condition used for propulsive efficiency
s.Env.SPPH_phis = [0.05 0.2 NaN NaN];           % Constant phi values, for each of one an envelope is created
s.Env.SPPH_Phis = [NaN NaN 0.4 0.6];            % Constant Phi values, for each of one an envelope is created
                                                % The length of SPPH_phis same. For each element i, only ONE of the two can
                                                % be specified. The other must be NaN.
                                                
                                                
           
%% Functions & Dependencies

% TP take-off parameter correlation [N2/m2/W], s in [m]. Based on Raymer
% Fig. 5.4, where s = take-off distance to 50ft height
f.TOP_TP = @(s) 0.084958084*s + 6.217443298;

% TF take-off parameter correlation [N/m2], s in [m]. Based on Raymer
% Fig. 5.4
f.TOP_TF = @(s) 6.444*s + 1266.28;
        
% Normalized rotor sizing of DP system: D^2/W [m2/N] (general formulation)
f.D2W_LEDP = @(WS,AR,p) (p.geom.b_dp/p.N/(1+p.geom.dy))^2*AR/WS;

% Normalized rotor sizing of DP system: D^2/W [m2/N] (LLM-specific formulation)
f.D2W_LLM = @D2W_LLM;

% Normalized rotor sizing of non-DP system: D^2/W [m2/N] (Note that b_dp
% represents the span fraction occupied by a SINGLE rotor in this case)
% f.D2W_conv = @(WS,b_conv,N,AR) (b_conv/N)^2*AR/WS;
f.D2W_conv = @(WS,AR,p) (p.geom.b_conv/p.N_conv)^2*AR/WS;

% Thrust lapse: T_max/T_max_SL [-]
f.Alpha = @(rho,M,var) (rho/var.rho_SL).^0.75;
% Thrust lapse: T_max/T_max_SL [-]
f.AlphaThrust = @(alt,mach) obj.Aircraft.PerformanceParameters.ThrustAltMach(alt,mach);
f.AlphaPower = @(alt,mach) obj.Aircraft.PerformanceParameters.PowerAltMach(alt,mach);

% Thermal efficiency lapse of turbojet/turbfan engine (Based on Raymer
% Sixth Edition, Eq. 13.9, p. 479). Only used for MISSION ANALYSIS, not in
% constraint diagram! Modified to keep eta_gt constant below 15% throttle
% (~idle). 
xiMin = 0.15;   % Minimum throttle setting below which SFC is constant, as fraction of de-rated engine
fr = 1;         % Flat-rated power over de-rated power of engine. Set to 1 for engines which are not flat-rated
f.etagt = @(xi,M)  1./(0.1./xiMin + 0.24./xiMin.^0.8 + 0.66*xiMin.^0.8 + ...
                          0.1*M.*(1./xiMin-xiMin)) + ...
                      0.5*(abs(sign(xi*fr-xiMin)) + sign(xi*fr-xiMin)).* ...
                      (1./(0.1./(xi*fr) + 0.24./(xi*fr).^0.8 + 0.66*(xi*fr).^0.8 + ...
                          0.1*M.*(1./(xi*fr)-xi*fr)) - ...
                      1./(0.1./xiMin + 0.24./xiMin.^0.8 + 0.66*xiMin.^0.8 + ...
                          0.1*M.*(1./xiMin-xiMin))); 
                     
% Drag model: two-term (asymmetric) parabolic polar
f.CD = @(CD0,CL_iso,CL_minD,AR,e) CD0 + (CL_iso-CL_minD).^2/(pi*AR*e);

%% TODO

DatabaseHandle = obj.Controller.getModuleHandle('Database');

% Weight correlations (per component instance!)
% Turboshaft weight in [kg] as a function of shaft
% power in [W], based on Roskam Part 5, Figure 6.2.
% f.W.GT = @(P) 0.45359*10.^((log10(P/745.7)-0.011405)/1.1073);
f.W.GT = @(P) obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
            'Power',P/1000);

% Turbofan weight [kg] versus turbofan thrust in [N], based on Roskam Part
% 5, Figure 6.1.
% f.W.TF = @(T) 0.45359*220*(T/const.g/0.45359/1000).^0.9759;
f.W.TF = @(T) obj.Controller.getSetting('GTpowerDensity')*DatabaseHandle.getReferenceEngine2('EngineMass', ...
            'StaticThrust',T/1000);

% OEM in [kg] as a function of MTOM [kg], based on ROSKAM Part 1,
% Table 2.15 (in lb: 10.^((log10(MTOM)-AA)/BB))
% AA = 0.3774; BB = 0.9647;   % Regional turboprop aircraft
% AA = 0.0833; BB = 1.0383;   % Transport jets
%Not used, uses Initiator OEM database correlation
% f.W.OEM_TF = @(MTOM) 0.45359*10.^((log10(MTOM/0.45359)-0.0833)/1.0383);
% f.W.OEM_TP = @(MTOM) 0.45359*10.^((log10(MTOM/0.45359)-0.3774)/0.9647);

% OEM [kg] as a function of MTOM [kg], based on RAYMER p. 13
% A = 0.96; C = -0.05; for regional TP
% A = 1.02; C = -0.06; for commercial transport jet
% k = 1.00 for fixed-sweep wings, k = 1.04 for variable-sweep.
% f.W.OEM_TF = @(MTOM) MTOM*1.02*(MTOM/0.45359)^(-0.06)*1.00;
% f.W.OEM_TP = @(MTOM) MTOM*0.96*(MTOM/0.45359)^(-0.05)*1.00;

% Electrical machine weight in [kg] as a function of installed power in
% [W]. Using a constant power density for now.
f.W.EM = @(P) P/p.SP.EM;

% Propulsive efficiency of ISOLATED propulsors of DP array. Correction
% factor 0.88 based on MSc thesis of Jacopo Zamboni. 
f.etap = @(Tc) 0.88*2./(1+(1+8*Tc/pi).^0.5);

% Anonymous function for BL profile, used for BLI model
% u/U_edge as a function of (y/d99); both evaluated in [0,1], such that 
% u/U = 0 at y/d99 = 0, and u/U = 1 at y/d99 = 1. 
% f.BLprofile = @(y) y.^(1/7);      % Typical flat plate turbulent BL profile
f.BLprofile = @(y) (0.7848*y.^4 - 2.1*y.^3 + 0.9676*y.^2 + 1.227*y + 0.1193)/0.9987; % From Biagio's experiment

%% Notes
% Note regarding current nomenclature: the symbols used to designate 
% some of the variables has changed over the course of developing this
% code. This should be fixed throughout the code, but for now:
%   - Throttle is indicated with "xi". 
%   - "phi" is the supplied power ratio.
%   - "Phi" is the shaft power ratio, although this variable is represented 
%       with "Psi" in literature (see the paper of de Vries, Brown & Vos, 
%       2018)
%   - The thrust share provided by the propulsors (which is related to Phi)
%       is indicated using "Chi", which is not (only) the thrust of the 
%       aircraft, but the thrust produced by the DP propulsors divided by
%       the total thrust of the aircraft.
%
% Note regarding the "throttle":
%   - For powertrain architectures containing a gas turbine (conventional,
%       turboelectric, serial, parallel, PTE or SPPH), this refers to the
%       throttle setting of the gas turbine, P_gt/P_gt_available, where
%       P_gt_available is the maximum power available in the given flight
%       condition.
%   - For fully electric architectures:
%       - For an e-1 or dual-e architecture, throttle refers to the
%           throttle setting of the primary electrical machine, P_gb/P_EM1,
%           where P_EM1 is the installed power of the primary electrical
%           machine. Since it is assumed to present no power lapse with
%           altitude or Mach, it is equal to the available power.
%       - For an e-2 architecture, throttle refers to the throttle setting
%           of the secondary electrical machine, P_s2/P_EM2, since this
%           layout contains no primary electrical machine.

 												
end
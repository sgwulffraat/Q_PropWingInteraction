function [Aero] = StabilityAero(obj,WingApex,Aero,AircraftData)
%% This function calculates the aerodynamic parameters required in the 
% stability and controllability equations at the relevant flight and 
% configuration conditions

%% Geometry
Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');
EqWing = equivalentWing(Wing);      
%NB eqwing area = wing area in initiator
MGC = Wing.Area/Wing.Span;                          % mean geometric chord                                   
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);                                              
AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;

% determine how much the wing has been shifted from its original location
WingShift = WingApex - Wing.Position(1);

% Tail Section
if ~strcmp(AircraftData.EngineType(1),'DuctedFan') && ~isempty(obj.Aircraft.findPart('HorizontalTail')) && ~isempty(obj.Aircraft.findPart('VerticalTail'))
    Tail = obj.Aircraft.findPart('HorizontalTail');
    TailAspectRatio = obj.Controller.getSetting('HorizontalTailAspectRatio');
end

KinkLoc = Wing.Span/2*Wing.SectionPositions(2);                 % if no kink this automatically gives the tip
% WingRootFus = Wing.RootChord - (Wing.RootChord*(1-Wing.Tapers(1)))/KinkLoc*(max(obj.Aircraft.Parts.Fuselage.Cabins{1}.FloorWidth/2));
% WingAreaNet = Wing.Area - 2*(Wing.RootChord+WingRootFus)/2*(max(obj.Aircraft.Parts.Fuselage.Cabins{1}.FloorWidth/2));
% ApexToFusRootLE = (max(obj.Aircraft.Parts.Fuselage.Cabins{1}.FloorWidth/2))*tand(Wing.SweepsLE(1)); % distance from apex of wing to LE of the chord at fuselage 
WingRootFus = Wing.RootChord - (Wing.RootChord*(1-Wing.Tapers(1)))/KinkLoc*(Fuselage.Diameter/2);
WingAreaNet = Wing.Area - 2*(Wing.RootChord+WingRootFus)/2*(Fuselage.Diameter/2);
ApexToFusRootLE = (Fuselage.Diameter/2)*tand(Wing.SweepsLE(1)); % distance from apex of wing to LE of the chord at fuselage 

%% Wing position dependent parameters
% Determine the longitudinal distance from the wing fuselage root to the 
% fuselage nose, Torenbeek Fig E-13
Lfn = WingApex+ApexToFusRootLE;

%% HLD analysis
HLDresults = obj.Controller.getModuleResults('HLDAnalysis');

%% Prandtl-Glauert corrections => wing only!!! for tail, Vh/V has an influence on the mach number the tail sees!
Aero.Beta.Wing.Cruise = sqrt(1-Aero.Mach.Cruise^2);
Aero.Beta.Wing.Landing = sqrt(1-Aero.Mach.Landing^2);
Aero.Beta.Wing.Takeoff = sqrt(1-Aero.Mach.Takeoff^2);

%eta depends on airfoil lift curve slope and prandtl-glauert correction
%** If the airfoil lift-curve slope as function of Mach is not known from experimental data, just approximate ? with 0.97
%Cla = airfoil lift curve slope of the airfoil of the main wing
Aero.Eta.Wing.Cruise = 0.97;%Cla.Wing/(2*pi/Aero.Beta.Wing.Cruise); %should be approximately 0.97
Aero.Eta.Wing.Landing = 0.97;%Cla.Wing/(2*pi/Aero.Beta.Wing.Landing);
Aero.Eta.Wing.Takeoff = 0.97;%Cla.Wing/(2*pi/Aero.Beta.Wing.Takeoff);

%% Lift curve slopes DATCOM method - Cruise
Aero.CLa.Wing.Cruise = (2*pi*AR)/(2+sqrt(4+((AR*Aero.Beta.Wing.Cruise)/Aero.Eta.Wing.Cruise)^2*(1+((tand(EqWing.Sweep(0.5))^2)/(Aero.Beta.Wing.Cruise^2)))));
% Correction factor for fuselage -  % Torenbeek E-30 & E-33
Aero.KWB.Cruise = (1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Cruise)*Fuselage.Diameter^2/Wing.Area;
% Lift curve slope of wing+fuselage, cruise 
% In this equation the Cla of wing is taken from datcom, the correction
% factor from Torenbeek.
Aero.CLa.WingFuselage.Cruise = Aero.CLa.Wing.Cruise*Aero.KWB.Cruise ;
%-% Addition of the power on case
%MH: switched off
% if strcmp(AircraftData.EngineType,'TurboProp')
%     % Lift curve slope determined in slipstream influence calculations
%     Aero.CLa.Wing.CruisePower = Aero.Prop.CLa.Wing.CruisePower;
% else  % all other engines require the datcom lift curve slope
    Aero.CLa.Wing.CruisePower = Aero.CLa.Wing.Cruise;
% end
Aero.KWB.CruisePower = (1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.CruisePower)*Fuselage.Diameter^2/Wing.Area;
Aero.CLa.WingFuselage.CruisePower = Aero.CLa.Wing.CruisePower*Aero.KWB.CruisePower;

%% Lift curve slopes DATCOM method - Landing
% Correction of lift curve slope for landing (flapped)
% Lift curve slope - corrected for flaps 
Aero.CLa.Wing.Landing = HLDresults.CLalpha.Land;

% Correction factor for fuselage -  % Torenbeek E-30 & E-33 THIS IS ONLY
% FOR SMALL ANGLES!!!!!
Aero.KWB.Landing = 1;%(1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Landing)*Fuselage.Diameter^2/Wing.Area;
% CLa of wing and fuselage Torenbeek E-30 - Landing
Aero.CLa.WingFuselage.Landing = Aero.CLa.Wing.Landing*Aero.KWB.Landing;
% Add power-on case for propeller slipstream section


%% prop no flap effects in combination with slipstream?
%MH: switched off
% if strcmp(AircraftData.EngineType,'TurboProp')
%     %assume same effect on flapped??
%     CLaWingCleanLndPower = (Aero.Prop.CLa.Wing.LandingPower/Aero.Prop.CLa.Wing.Landing)* Aero.CLa.Wing.Landing; 
% else % All other engine types result in empirical power-on conditions
    CLaWingCleanLndPower = Aero.CLa.Wing.Landing;
% end
% Determine power-on values
%DfCL0DfCl0LandingPower = (CLaWingCleanLndPower/Clalfasection)*AlfaratioFlapsLanding*KB;
Aero.CLa.Wing.LandingPower = CLaWingCleanLndPower; %FLAPS here
%(1 + (DfCL0DfCl0LandingPower*((1 + 0.78*AircraftData.Flap.ChordRatio)*(1 - cfcilanding*sind(Aero.FlapDeflection.Landing)^2)-1)));
Aero.KWB.LandingPower = 1;% THIS IS ONLY
% FOR SMALL ANGLES!!!!!(1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.LandingPower)*Fuselage.Diameter^2/Wing.Area;
Aero.CLa.WingFuselage.LandingPower = Aero.CLa.Wing.LandingPower*Aero.KWB.LandingPower;

%% Lift curve slopes DATCOM method - Takeoff
% Correction of lift curve slope for takeoff (flapped)
% Lift curve slope corrected for flaps
Aero.CLa.Wing.Takeoff = HLDresults.CLalpha.Takeoff;

% Correction factor for fuselage -  % Torenbeek E-30 & E-33 THIS IS ONLY
% FOR SMALL ANGLES!!!!!
Aero.KWB.Takeoff = 1;%(1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Takeoff)*Fuselage.Diameter^2/Wing.Area;
% CLa of wing and fuselage at takeoff - Torenbeek E-30
Aero.CLa.WingFuselage.Takeoff = Aero.CLa.Wing.Takeoff*Aero.KWB.Takeoff;

%% prop no flap effects in combination with slipstream?
% Use calculated values for case where turboprop slipstream is present
%MH: switched off
% if strcmp(AircraftData.EngineType,'TurboProp')
%     %assume same effect on flapped??
%     CLaWingCleanTakeoffPower = (Aero.Prop.CLa.Wing.TakeoffPower/Aero.Prop.CLa.Wing.Takeoff)* Aero.CLa.Wing.Takeoff;
% else % All other cases do not include a slipstream calculation
    CLaWingCleanTakeoffPower = Aero.CLa.Wing.Takeoff;
% end
% Determine power-on values
% DfCL0DfCl0TakeoffPower = (CLaWingCleanTakeoffPower/Clalfasection)*AlfaratioFlapsTakeoff*KB;
Aero.CLa.Wing.TakeoffPower = CLaWingCleanTakeoffPower;% FLAPS here 
%*(1 + (DfCL0DfCl0TakeoffPower*((1 + 0.5*AircraftData.Flap.ChordRatio)*(1 - cfcitakeoff*sind(Aero.FlapDeflection.Takeoff)^2)-1)));
Aero.KWB.TakeoffPower = 1;%THIS IS ONLY
% FOR SMALL ANGLES!!!!!(1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.TakeoffPower)*Fuselage.Diameter^2/Wing.Area;
Aero.CLa.WingFuselage.TakeoffPower = Aero.CLa.Wing.TakeoffPower*Aero.KWB.TakeoffPower;

%% Calculation of aerodynamic centers (Carpet plots) for lifting surfaces at subsonic speeds
% Aerodynamic centers - speed dependent
Aero.XAC.Wing.Cruise = TBFIGE10(obj,AR,Aero.Mach.Cruise,abs(EqWing.Sweep(0.25)),EqWing.Taper);
Aero.XAC.Wing.Landing = TBFIGE10(obj,AR,Aero.Mach.Landing,abs(EqWing.Sweep(0.25)),EqWing.Taper);
Aero.XAC.Wing.Takeoff = TBFIGE10(obj,AR,Aero.Mach.Takeoff,abs(EqWing.Sweep(0.25)),EqWing.Taper);

if EqWing.Sweep(0.25) < 0
    % assuming that forward sweep moves aerodynamic center in the other direction
    % Determine the aerodynamic center of the wing everything relative to
    % quarter chord position!
    Aero.XAC.Wing.Cruise = 0.25-(Aero.XAC.Wing.Cruise-0.25);
    Aero.XAC.Wing.Landing = 0.25-(Aero.XAC.Wing.Landing-0.25);
    Aero.XAC.Wing.Takeoff = 0.25-(Aero.XAC.Wing.Takeoff-0.25);
end


%% fuselage contribution to AC Torenbeek E-36
% Note-replaced by ESDU method Tom Schouten (2017)
% note, esdu moves wing fuselage aerodynamic center to .16 mac....??? =>
% use torenbeek for consistency (shouldn't differ to much, actually)
% Power-off
dF1AC_cruise = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Cruise*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_landing = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Landing*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_takeoff = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Takeoff*Wing.Area*MAC);        % Torenbeek E-37
dF2AC = (0.273/(1+EqWing.Taper))*((Fuselage.Diameter*MGC*(Wing.Span-Fuselage.Diameter))/(MAC^2*(Wing.Span+2.15*Fuselage.Diameter)))*tand(EqWing.Sweep(0.25));     % Torenbeek E-38
dFAC_TB(1) = dF1AC_cruise + dF2AC;
dFAC_TB(2) = dF1AC_landing + dF2AC;
dFAC_TB(3) = dF1AC_takeoff + dF2AC;
%Power
dF1AC_cruiseP = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.CruisePower*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_landingP = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.LandingPower*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_takeoffP = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.TakeoffPower*Wing.Area*MAC);        % Torenbeek E-37
dFAC_TB(4) = dF1AC_cruiseP + dF2AC;
dFAC_TB(5) = dF1AC_landingP + dF2AC;
dFAC_TB(6) = dF1AC_takeoffP + dF2AC;
% Comment to use ESDU
Aero.XAC.WingFuselage.Cruise        = Aero.XAC.Wing.Cruise + dFAC_TB(1);
Aero.XAC.WingFuselage.Landing       = Aero.XAC.Wing.Landing + dFAC_TB(2);
Aero.XAC.WingFuselage.Takeoff       = Aero.XAC.Wing.Takeoff + dFAC_TB(3);
Aero.XAC.WingFuselage.CruisePower   = Aero.XAC.Wing.Cruise + dFAC_TB(4);
Aero.XAC.WingFuselage.LandingPower  = Aero.XAC.Wing.Landing + dFAC_TB(5);
Aero.XAC.WingFuselage.TakeoffPower  = Aero.XAC.Wing.Takeoff + dFAC_TB(6);



% %% Fuselage contribution to AC (ESDU datasheet 76015)
% % 4 figures determine coefficients of the empirical relation
% % Figures 1 and 3 are flow-independent (geometry only)
% % Figures 2 and 4 are flow-dependent and are calculated for each flight case
% % Preliminaries calculated for ease of access in function calls
% casenames = {'Cruise','Landing','Takeoff'};
% casenamesPower = cellfun(@(x) [x,'Power'],casenames,'UniformOutput',false);
% Length_N = Fuselage.Length - WingApex - EqWing.RootChord; 
% CLa_vec  = [Aero.CLa.Wing.(casenames{1}); Aero.CLa.Wing.(casenames{2}); Aero.CLa.Wing.(casenames{3})];
% CLaP_vec = [Aero.CLa.Wing.(casenamesPower{1}); Aero.CLa.Wing.(casenamesPower{2}); Aero.CLa.Wing.(casenamesPower{3})];
% Beta_vec = [Aero.Beta.Wing.(casenames{1}); Aero.Beta.Wing.(casenames{2}); Aero.Beta.Wing.(casenames{3})];
% 
% % Factor F can be read from the carpet plot Figure 1
% F = ESDU76015F1(obj,Length_N,WingApex,EqWing.RootChord);
% % K1 is determined from a cross-plot interpolation of Figures 3A, 3B and 3C
% K1(1) = ESDU76015F3A(obj,AR,EqWing.Taper,EqWing.Sweep(0.5));
% K1(2) = ESDU76015F3B(obj,AR,EqWing.Taper,EqWing.Sweep(0.5));
% K1(3) = ESDU76015F3C(obj,AR,EqWing.Taper,EqWing.Sweep(0.5));
% % Interpolating for the ratio d/b for the aircraft
% ratio_ref = [0.08; 0.12; 0.16];
% K1        = min(0,interp1(ratio_ref,K1,Fuselage.Diameter/Wing.Span,'linear','extrap'));
% % Factors G and K2 depend on the flight velocity (in Beta_vec)
% for i = 1:length(Beta_vec)
%     % G is taken from Figure 2
%     G(i) = ESDU76015F2(obj,Beta_vec(i),Fuselage.Diameter,EqWing.RootChord);
%     % K2 is taken from Figure 4
%     K2(i) = ESDU76015F4(obj,AR,Beta_vec(i),EqWing.Sweep(0.5));
%     % Determine the influence of the fuselage on the AC location
%     dXACf(i) = (EqWing.RootChord*Fuselage.Diameter^2*F*G(i))/(MAC*CLa_vec(i)*Wing.Area) * ...
%                (1 + 0.15*(Fuselage.Height/Fuselage.Diameter-1)) - (K1 + EqWing.Taper*K2(i));
%     dXACf_P(i) = (EqWing.RootChord*Fuselage.Diameter^2*F*G(i))/(MAC*CLaP_vec(i)*Wing.Area) * ...
%                (1 + 0.15*(Fuselage.Height/Fuselage.Diameter-1)) - (K1 + EqWing.Taper*K2(i));
% end
% % Set to difference values as previously used from Torenbeek method
% dFAC_cruise  = -dXACf(1);
% dFAC_landing = -dXACf(2);
% dFAC_takeoff = -dXACf(3);
% % AC of wing and fuselage
% Aero.XAC.WingFuselage.Cruise = Aero.XAC.Wing.Cruise + dFAC_cruise;
% Aero.XAC.WingFuselage.Landing = Aero.XAC.Wing.Landing + dFAC_landing;
% Aero.XAC.WingFuselage.Takeoff = Aero.XAC.Wing.Takeoff + dFAC_takeoff;
% 
% % AC of wing and fuselage in power-on
% dFAC_cruisePower  = -dXACf_P(1);
% dFAC_landingPower = -dXACf_P(2);
% dFAC_takeoffPower = -dXACf_P(3);
% Aero.XAC.WingFuselage.CruisePower = Aero.XAC.Wing.Cruise + dFAC_cruisePower;
% Aero.XAC.WingFuselage.LandingPower = Aero.XAC.Wing.Landing + dFAC_landingPower;
% Aero.XAC.WingFuselage.TakeoffPower = Aero.XAC.Wing.Takeoff + dFAC_takeoffPower;
%______________________________________________________________________________
%
%% Nacelle contribution to AC: Torenbeek E-41
% Preallocation 
XACnCruise = zeros(1,length(AircraftData.NumberOfEngines));
XACnLand = zeros(1,length(AircraftData.NumberOfEngines));
XACnTakeoff = zeros(1,length(AircraftData.NumberOfEngines));
XACnCruiseP= zeros(1,length(AircraftData.NumberOfEngines));
XACnLandP= zeros(1,length(AircraftData.NumberOfEngines));
XACnTakeoffP= zeros(1,length(AircraftData.NumberOfEngines));
% Correction for DUUC 
if ~(strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))
    % For the DUUC will the "nacelle" considered as a horizontal
    % stabilizer, hence this does not belong to the tail-less aircraft
    % calculations
    XACnCruise = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.Cruise);             % Torenbeek E-41
    XACnLand = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.Landing);
    XACnTakeoff = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.Takeoff);
    XACnCruiseP = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.CruisePower);
    XACnLandP = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.LandingPower);
    XACnTakeoffP = (AircraftData.KN.*AircraftData.LN.*AircraftData.NacelleDiameter.^2)./(Wing.Area*MAC*Aero.CLa.WingFuselage.TakeoffPower);   
end
% Sum to determine values 
Aero.XAC.Nacelle.Cruise = sum(XACnCruise);
Aero.XAC.Nacelle.Landing = sum(XACnLand);
Aero.XAC.Nacelle.Takeoff = sum(XACnTakeoff);
% Same for power-on values
Aero.XAC.Nacelle.CruisePower = sum(XACnCruiseP);
Aero.XAC.Nacelle.LandingPower = sum(XACnLandP);
Aero.XAC.Nacelle.TakeoffPower = sum(XACnTakeoffP);

%check
% Correction for turboprop in windmilling condition
if strcmp(AircraftData.EngineType(1),'TurboProp') || (strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))
    % Power-off windmilling effect on the aerodynamic centre
    Aero.XAC.Windmill.Cruise  = - 0.05*AircraftData.NumberOfBlades*AircraftData.FanDiameter^2*(LEMAC+MAC*0.25-AircraftData.FanX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Cruise);
    Aero.XAC.Windmill.Landing = - 0.05*AircraftData.NumberOfBlades*AircraftData.FanDiameter^2*(LEMAC+MAC*0.25-AircraftData.FanX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Landing);
    Aero.XAC.Windmill.Takeoff = - 0.05*AircraftData.NumberOfBlades*AircraftData.FanDiameter^2*(LEMAC+MAC*0.25-AircraftData.FanX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Takeoff);
end


% Determine the Thrust contribution to XAC: Torenbeek -- %%%%% is for take
% off rotation and landing flare out!
%careful here, this is about the landing gear position!!!
%% these are for all thrust forces! so also props; not engine type dependent

%isn't stability in engine off condition sizing? => so why consider thrust
%on ac?

 %%NB double check how this equation is solved! moment positions seem different per case (in flight/rotation)
%         XgCGTakeoff = -Aero.ThrustWeight*(AircraftData.ZT./(MAC*AircraftData.NumberOfEngines));
%         XgCGLanding = -Aero.ThrustWeight*(AircraftData.WeightResults.HarmonicMission.MLM/AircraftData.WeightResults.HarmonicMission.MTOM)*(AircraftData.ZT./(MAC*AircraftData.NumberOfEngines));
%         Aero.XAC.Thrust.Landing = sum(XACtLanding);
%         Aero.XAC.Thrust.Takeoff = sum(XACtTakeoff);
%         Aero.XAC.Thrust.Cruise = 0;

       %FIX THIS + what about prop effects on pitching moment? 
       

        %-% TJESCHOUTEN comment:
    % According to slides AE3201 Systems Engineering
    % this contribution is zero for propellers as prop effects were included before
    % in the determination of (1-DEHDA) for stability
    % Windmilling should be added for power-off conditions 
%         for i = 1:AircraftData.NumberOfEngines
%             XACtTakeoff(i) = 0;%-Aero.ThrustWeight*(AircraftData.ZT(i))/(MAC);
%             XACtLanding(i) = 0;
%         end


% Full aircraft aerodynamic center summation
% Power-off
Aero.XAC.Aircraft.Cruise.Clean = Aero.XAC.WingFuselage.Cruise + Aero.XAC.Nacelle.Cruise;
Aero.XAC.Aircraft.Landing.Clean = Aero.XAC.WingFuselage.Landing + Aero.XAC.Nacelle.Landing;
Aero.XAC.Aircraft.Takeoff.Clean = Aero.XAC.WingFuselage.Takeoff + Aero.XAC.Nacelle.Takeoff;
% Power-on
Aero.XAC.Aircraft.CruisePower  = Aero.XAC.WingFuselage.CruisePower + Aero.XAC.Nacelle.CruisePower;
Aero.XAC.Aircraft.LandingPower = Aero.XAC.WingFuselage.LandingPower + Aero.XAC.Nacelle.LandingPower;
Aero.XAC.Aircraft.TakeoffPower = Aero.XAC.WingFuselage.TakeoffPower + Aero.XAC.Nacelle.TakeoffPower;

% Add contribution of windmilling propeller to the clean, power-off case
% Not required in power-on as the effect is accounted for in nacelle and wing-fuselage
if strcmp(AircraftData.EngineType(1),'TurboProp') || (strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))
    Aero.XAC.Aircraft.Cruise.Clean = Aero.XAC.Aircraft.Cruise.Clean + Aero.XAC.Windmill.Cruise;
    Aero.XAC.Aircraft.Landing.Clean = Aero.XAC.Aircraft.Landing.Clean + Aero.XAC.Windmill.Landing;
    Aero.XAC.Aircraft.Takeoff.Clean = Aero.XAC.Aircraft.Takeoff.Clean + Aero.XAC.Windmill.Takeoff;
end

% Determine aerodynamic center of the horizontal tail -> only used in
% TailObjectiveDUUC
if strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    HT = obj.Aircraft.Parts.HorizontalStabiliser.equivalentWing;
    Aero.XAC.Tail = (HT.MACLEPosition(1)+0.25*HT.MAC)/MAC;
end
%______________________________________________________________________________
%
%% Pitching moment about 0.25MAC 
%% Cruise - no flaps
% CL at zero alpha
%alpha where CL = 0 in degrees %what about wing incidence>?
alpha_CL0 = Aero.alpha_CL0.WingClean;
WingIncidence = Wing.Twists(1);
if alpha_CL0 > 0
    warning('alpha where CL = 0 larger than 0, this calculation may go wrong')
    %keyboard
end
% CL at zero alpha fuselage => i.e. with wing incidence
Aero.CL0.Cruise      = Aero.CLa.WingFuselage.Cruise*deg2rad(abs(alpha_CL0)+abs(WingIncidence));
Aero.CL0.CruisePower = Aero.CLa.WingFuselage.CruisePower*deg2rad(abs(alpha_CL0)+abs(WingIncidence));
% addition to pitching moment caused by fuselage E-39
Aero.CMac.Fuselage.Cruise      = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.Cruise)/(Aero.CLa.WingFuselage.Cruise));
Aero.CMac.Fuselage.CruisePower = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.CruisePower)/(Aero.CLa.WingFuselage.CruisePower));
% total aircraft pitcing moment
Aero.CMac.Aircraft.Cruise      = Aero.CMac.WingClean + Aero.CMac.Fuselage.Cruise;
Aero.CMac.Aircraft.CruisePower = Aero.CMac.WingClean + Aero.CMac.Fuselage.CruisePower;
% Aero.CMcg.Aircraft.Cruise      = Aero.CMac.Aircraft.Cruise + Aero.CLmax.Cruise * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.Cruise.Clean);
% Aero.CMcg.Aircraft.CruisePower = Aero.CMac.Aircraft.CruisePower + Aero.CLmax.Cruise * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.CruisePower);

Aero.CMcg.Aircraft.Cruise      = Aero.CMac.Aircraft.Cruise + Aero.CL.Cruise * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.Cruise.Clean);
Aero.CMcg.Aircraft.CruisePower = Aero.CMac.Aircraft.CruisePower + Aero.CL.Cruise * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.CruisePower);


%% Landing - flaps out
[Cm25_wing_flaps_Landing,dCm25dfLanding] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,EqWing.Sweep(0.25),'Landing');
[Cm25_wing_flaps_Landing_Power,dCm25df_PowerLanding] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,EqWing.Sweep(0.25),'Landing',true);
% CL at zero alpha fuselage => i.e. with wing incidence
Aero.CL0.Landing        = Aero.CLa.WingFuselage.Landing*deg2rad(abs(alpha_CL0+HLDresults.TE.DeltaAlpha0Lift.Land)+abs(WingIncidence));%LE no influence on alpha zero lift assumed
Aero.CL0.LandingPower   = Aero.CLa.WingFuselage.LandingPower*deg2rad(abs(alpha_CL0+HLDresults.TE.DeltaAlpha0Lift.Land)+abs(WingIncidence));
% pitching moment of wing about AC with landing flaps, converting from
% 0.25MAC to AC Cm25_wing_flaps_Landing
Aero.CMac.DeltaFlaps.Landing      = dCm25dfLanding       - (Aero.CLmax.Landing-Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.Landing.Clean);
Aero.CMac.DeltaFlaps.LandingPower = dCm25df_PowerLanding - (Aero.CLmax.Landing-Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.LandingPower);
% Pitching moment around 0.25MAC at landing
Aero.CMC4Wing.Landing       = Cm25_wing_flaps_Landing;
Aero.CMC4Wing.LandingPower  = Cm25_wing_flaps_Landing_Power;
% addition to pitching moment caused by fuselage E-39
Aero.CMac.Fuselage.Landing      = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.Landing)/(Aero.CLa.WingFuselage.Landing));
Aero.CMac.Fuselage.LandingPower = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.LandingPower)/(Aero.CLa.WingFuselage.LandingPower));
% total aircraft pitcing moment
Aero.CMac.Aircraft.Landing      = Aero.CMac.WingClean + Aero.CMac.DeltaFlaps.Landing      + Aero.CMac.Fuselage.Landing;
Aero.CMac.Aircraft.LandingPower = Aero.CMac.WingClean + Aero.CMac.DeltaFlaps.LandingPower + Aero.CMac.Fuselage.LandingPower;
Aero.CMcg.Aircraft.Landing      = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.Landing.Clean);
Aero.CMcg.Aircraft.LandingPower = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.LandingPower);
Aero.CM4C.Aircraft.Landing      = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * (0.25-Aero.XAC.Aircraft.Landing.Clean);
Aero.CM4C.Aircraft.LandingPower      = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * (0.25-Aero.XAC.Aircraft.LandingPower);
    
%% Takeoff - flaps out
[Cm25_wing_flaps_Takeoff,dCm25dfTakeoff] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,EqWing.Sweep(0.25),'Takeoff');
[Cm25_wing_flaps_Takeoff_Power,dCm25df_PowerTakeoff] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,EqWing.Sweep(0.25),'Takeoff',true);
% CL at zero alpha fuselage => i.e. with wing incidence
Aero.CL0.Takeoff        = Aero.CLa.WingFuselage.Takeoff*deg2rad(abs(alpha_CL0)+abs(HLDresults.TE.DeltaAlpha0Lift.Takeoff)+abs(WingIncidence));%LE no influence on alpha zero lift assumed
Aero.CL0.TakeoffPower   = Aero.CLa.WingFuselage.TakeoffPower*deg2rad(abs(alpha_CL0)+abs(HLDresults.TE.DeltaAlpha0Lift.Takeoff)+abs(WingIncidence));

% 
% determining the CL of the aircraft at rotation, i.e. this is not the same
% as CL required to "lift" the weight of the aircraft at rotation speed.
% Tail must rotate the aircraft, such that AoA is increased, to achieve a
% lift required to take-off
Aero.CL.Rotation.Takeoff      = Aero.CLa.WingFuselage.Takeoff*deg2rad(abs(alpha_CL0)+abs(HLDresults.TE.DeltaAlpha0Lift.Takeoff)+abs(WingIncidence));
Aero.CL.Rotation.TakeoffPower = Aero.CLa.WingFuselage.TakeoffPower*deg2rad(abs(alpha_CL0)+abs(HLDresults.TE.DeltaAlpha0Lift.Takeoff)+abs(WingIncidence));
%-% This is where the one-engine-out can already show effect
Aero.CMac.DeltaFlaps.Takeoff      = dCm25dfTakeoff - (Aero.CLmax.Takeoff-Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.Takeoff.Clean);
Aero.CMac.DeltaFlaps.TakeoffPower = dCm25df_PowerTakeoff - (Aero.CLmax.Takeoff-Aero.CLmax.Clean)*(0.25-Aero.XAC.Aircraft.TakeoffPower);
% Pitching moment around 0.25MAC at takeoff
Aero.CMC4Wing.Takeoff      = Cm25_wing_flaps_Takeoff;
Aero.CMC4Wing.TakeoffPower = Cm25_wing_flaps_Takeoff_Power;
% addition to pitching moment caused by fuselage E-39
% %isnt cl0 same as clr? => at alpha =0, wing has incidence?
Aero.CMac.Fuselage.Takeoff      = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.Takeoff)/(Aero.CLa.WingFuselage.Takeoff));
Aero.CMac.Fuselage.TakeoffPower = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.TakeoffPower)/(Aero.CLa.WingFuselage.TakeoffPower));
% total aircraft pitcing moment
Aero.CMac.Aircraft.Takeoff      = Aero.CMac.WingClean + Aero.CMac.DeltaFlaps.Takeoff      + Aero.CMac.Fuselage.Takeoff;
Aero.CMac.Aircraft.TakeoffPower = Aero.CMac.WingClean + Aero.CMac.DeltaFlaps.TakeoffPower + Aero.CMac.Fuselage.TakeoffPower;
Aero.CMcg.Aircraft.Takeoff      = Aero.CMac.Aircraft.Takeoff + Aero.CLmax.Takeoff * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.Takeoff.Clean);
Aero.CMcg.Aircraft.TakeoffPower = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * ((AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC-Aero.XAC.Aircraft.TakeoffPower);
Aero.CM4C.Aircraft.TakeoffPower      = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * (0.25-Aero.XAC.Aircraft.TakeoffPower);

%
%% Horizontal tail lift curve slope
%Determine the tail lift slope for the conventional and three-surface aircraft
if (strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
        strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
        strcmp(obj.Aircraft.Type,'ThreeSurface') == 1) && ~strcmp(AircraftData.EngineType(1),'DuctedFan') && ~isempty(obj.Aircraft.findPart('HorizontalTail')) && ~isempty(obj.Aircraft.findPart('VerticalTail'))
    
    TailSweepHC = Tail.Sweeps(0.5);
    % prandtl corrections
    Aero.Beta.Tail.Cruise = sqrt(1-(Aero.VhV*Aero.Mach.Cruise)^2);
    Aero.Beta.Tail.Takeoff = sqrt(1-(Aero.VhV*Aero.Mach.Takeoff)^2);
    Aero.Beta.Tail.Landing = sqrt(1-(Aero.VhV*Aero.Mach.Landing)^2);
    
    %eta depends on airfoil lift curve slope and prandtl-glauert correction
    %** If the airfoil lift-curve slope as function of Mach is not known from experimental data, just approximate ? with 0.97
    %Cla = airfoil lift curve slope of the airfoil of the main wing
    Aero.Eta.Tail.Cruise = 0.97;%Cla.Tail/(2*pi/Aero.Beta.Tail.Cruise); %should be approximately 0.97
    Aero.Eta.Tail.Landing = 0.97;%Cla.Tail/(2*pi/Aero.Beta.Tail.Landing);
    Aero.Eta.Tail.Takeoff = 0.97;%Cla.Tail/(2*pi/Aero.Beta.Tail.Takeoff);

    % Datcom lift slope - The sweep is hardcoded for now
    Aero.CLa.Tail.Cruise = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.Cruise/Aero.Eta.Tail.Cruise)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Cruise^2)))));
    Aero.CLa.Tail.Takeoff = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.Takeoff/Aero.Eta.Tail.Takeoff)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Takeoff^2)))));
    Aero.CLa.Tail.Landing = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.Landing/Aero.Eta.Tail.Landing)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Landing^2)))));
    % tail lift curve for turbo prop effects
    if strcmp(AircraftData.EngineType(1),'TurboProp') && isfield(Aero,'VhVPower')
        % Use VhVPower calculated for slipstream in case of turboprop
        Aero.Beta.Tail.CruisePower = sqrt(1-(Aero.VhVPower.Cruise*Aero.Mach.Cruise)^2);
        Aero.Beta.Tail.TakeoffPower = sqrt(1-(Aero.VhVPower.Takeoff*Aero.Mach.Takeoff)^2);
        Aero.Beta.Tail.LandingPower = sqrt(1-(Aero.VhVPower.Landing*Aero.Mach.Landing)^2);
    else % use the power-off tail beta for the determination of the Datcom lift curve slope
        Aero.Beta.Tail.CruisePower  = Aero.Beta.Tail.Cruise;
        Aero.Beta.Tail.TakeoffPower = Aero.Beta.Tail.Takeoff;
        Aero.Beta.Tail.LandingPower = Aero.Beta.Tail.Landing;
        Aero.VhVPower.Cruise = Aero.VhV;%sqrt(1-Aero.Beta.Tail.CruisePower^2)/Aero.Mach.Cruise;
        Aero.VhVPower.Takeoff = Aero.VhV;%sqrt(1-Aero.Beta.Tail.TakeoffPower^2)/Aero.Mach.Takeoff;
        Aero.VhVPower.Landing = Aero.VhV;%sqrt(1-Aero.Beta.Tail.LandingPower^2)/Aero.Mach.Landing;
    end
    % Determine the datcom lift curve slope of the tail surface in power-on
    Aero.CLa.Tail.CruisePower = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.CruisePower/Aero.Eta.Tail.Cruise)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.CruisePower^2)))));
    Aero.CLa.Tail.TakeoffPower = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.TakeoffPower/Aero.Eta.Tail.Takeoff)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.TakeoffPower^2)))));
    Aero.CLa.Tail.LandingPower = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.LandingPower/Aero.Eta.Tail.Landing)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.LandingPower^2)))));
end
%______________________________________________________________________________
%
%% Canard lift slope canard and three-surface aircraft
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
        strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    Canard = obj.Aircraft.findPart('Canard');
    CanardAspectRatio = Canard.Span^2/Canard.Area;
    CanardSweepHC = Canard.Sweeps(0.5);
    Aero.Beta.Canard.Cruise = sqrt(1-(Aero.VcV*Aero.Mach.Cruise)^2);
    Aero.CLa.Canard.Cruise = (2*pi*CanardAspectRatio)/(2+sqrt(4+(CanardAspectRatio*Aero.Beta.Canard.Cruise/Aero.Eta)^2*(1+((tand(CanardSweepHC)^2)/(Aero.Beta.Canard.Cruise^2)))));
end
%______________________________________________________________________________
%
%% DUUC
% For the DUUC the CLalpha is the most interesting parameter. Depending on
% the flight phase (hence the power setting), a certain factor should be
% used to convert the CLaalpha of a ring-wing to a ducted fan system (DFS).

% Made by: Nick van den Dungen (2016)

if strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    
    % Aerodynamic Center
    Nacelle = obj.Aircraft.Parts.Engine1.Nacelle;
    Aero.XAC.Tail = ((Nacelle.Position(1) + 0.25*Nacelle.Section.Chord) - (LEMAC + WingShift))/MAC;
    
    % Make flight conditions struct
    Flight.Cruise.FlightMode    = 'Cruise';
    Flight.Cruise.Airspeed      = Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise;
    Flight.Cruise.Altitude      = obj.Aircraft.Requirements.Altitude;
    Flight.Cruise.OEI           = false;
    Flight.TakeOff.FlightMode   = 'TakeOff';
    Flight.TakeOff.Airspeed     = Aero.Velocity.VR.Takeoff;
    Flight.TakeOff.Altitude     = 0;
    Flight.Cruise.OEI           = false;
    Flight.Landing.FlightMode   = 'PowerOff';
    Flight.Landing.Airspeed     = Aero.Velocity.VS.Landing;
    Flight.Landing.Altitude     = 0;
    Flight.TakeOffOEI.FlightMode= 'TakeOff';
    Flight.TakeOffOEI.Airspeed  = Aero.Velocity.VR.Takeoff;
    Flight.TakeOffOEI.Altitude  = 0;
    Flight.TakeOffOEI.OEI       = true;    
    
    % Determine lift curve slope for ducted fans, for the various flight
    % conditions
    HTeffData.Cruise        = GeometryEstimation.getHTailEffectiveness(obj, Flight.Cruise, WingApex);
    HTeffData.TakeOff       = GeometryEstimation.getHTailEffectiveness(obj, Flight.TakeOff, WingApex);
    HTeffData.TakeOffOEI    = GeometryEstimation.getHTailEffectiveness(obj, Flight.TakeOffOEI, WingApex);
    HTeffData.Landing       = GeometryEstimation.getHTailEffectiveness(obj, Flight.Landing, WingApex);
    Aero.CLa.Tail.Cruise    = HTeffData.Cruise.CLalpha;
    Aero.CLa.Tail.Takeoff   = HTeffData.TakeOff.CLalpha;  
    Aero.CLa.Tail.TakeoffOEI= HTeffData.TakeOffOEI.CLalpha;
    Aero.CLa.Tail.Landing   = HTeffData.Landing.CLalpha;
    
    %%beun aan
    Aero.CLa.Tail.CruisePower = Aero.CLa.Tail.Cruise*1.5;
    Aero.CLa.Tail.TakeoffPower = Aero.CLa.Tail.Takeoff*1.5;
    Aero.CLa.Tail.LandingPower = Aero.CLa.Tail.Landing*1.5;
    Aero.VhVPower.Cruise = 0.97;
    Aero.VhVPower.Takeoff = 0.97;
    Aero.VhVPower.Landing = 0.97;
    
    TailAspectRatio = obj.Controller.Settings.nacelleaspectratio;
end
end
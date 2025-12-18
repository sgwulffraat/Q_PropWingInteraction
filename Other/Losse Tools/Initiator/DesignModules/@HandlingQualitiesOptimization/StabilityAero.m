function [Aero] = StabilityAero(obj,WingApex,Aero,AircraftData,TailAspectRatio)
%% This function calculates the aerodynamic parameters required in the 
% stability and controllability equations at the relevant flight and 
% configuration conditions

% Written by: Malcom Brown - 2016
% Modified by: Dario Cosenza - 2016
%% Geometry
Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');
EqWing = equivalentWing(Wing);                          
MGC = Wing.Area/Wing.Span;                          % mean geometric chord                                   
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);                                              
AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
WingSweepHC = EqWing.Sweep(0.5);
WingSweepQC = EqWing.Sweep(0.25);
Tail = obj.Aircraft.findPart('HorizontalTail');
% TailAspectRatio = Tail.Span^2/Tail.Area;

KinkLoc = Wing.Span/2*Wing.SectionPositions(2);                 % if no kink this automatically gives the tip
WingRootFus = Wing.RootChord - (Wing.RootChord*(1-Wing.Tapers(1)))/KinkLoc*(Fuselage.Diameter/2);
WingAreaNet = Wing.Area - 2*(Wing.RootChord+WingRootFus)/2*(Fuselage.Diameter/2);
ApexToFusRootLE = (Fuselage.Diameter/2)*tand(Wing.SweepsLE(1)); % distance from apex of wing to LE of the chord at fuselage 

%% Wing position dependent parameters
% Determine the longitudinal distance from the wing fuselage root to the 
% fuselage nose, Torenbeek Fig E-13
Lfn = WingApex+ApexToFusRootLE;

%% Prandtl corrections
Aero.Beta.Cruise = sqrt(1-Aero.Mach.Cruise^2);
Aero.Beta.Landing = sqrt(1-Aero.Mach.Landing^2);
Aero.Beta.Takeoff = sqrt(1-Aero.Mach.Takeoff^2);

%% Lift curve slopes DATCOM method - Cruise
Aero.CLa.Wing.Cruise = (2*pi*AR)/(2+sqrt(4+((AR*Aero.Beta.Cruise)/Aero.Eta)^2*(1+((tand(WingSweepHC)^2)/(Aero.Beta.Cruise^2)))));
%% Correction factor for fuselage -  % Torenbeek E-30 & E-33
Aero.KWB.Cruise = (1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Cruise)*Fuselage.Diameter^2/Wing.Area;
%% Lift curve slope of wing+fuselage, cruise 
% In this equation the Cla of wing is taken from datcom, the correction
% factor from Torenbeek.
Aero.CLa.WingFuselage.Cruise = Aero.CLa.Wing.Cruise*Aero.KWB.Cruise ;

%% The correction for turboprops is not being used at the moment
% correction for turboprops
% if strcmp(AircraftData.EngineType,'TurboProp')
%     Thrust = Aero.StartCruiseThrust;
%     AoA = [1 4];
%     Altitude = obj.Aircraft.Requirements.Altitude;
%     ATM = Atmosphere(Altitude);
%     V0 = obj.Aircraft.Requirements.CruiseMach * ATM.SpeedOfSound;
%     [Lift_Slipstream CL_Slipstream CL_Alpha_Slipstream] = LiftProp(obj,Altitude,Thrust,V0,AoA);
%     Aero.CLa.Wing.CruisePower = Aero.CLa.Wing.Cruise + CL_Alpha_Slipstream;
%     CT = Thrust/(1/2*ATM.Density*V0^2*Wing.Area);
%     CN_alpha = PropNormForce(obj,CT,obj.AircraftData.PropDiameter,obj.AircraftData.NumberOfBlades,obj.AircraftData.OneQ_Chord,obj.AircraftData.TwoQ_Chord,obj.AircraftData.ThreeQ_Chord,obj.AircraftData.NinetyFive_Chord,obj.AircraftData.BetaProp);
%     obj.Aero.CLa.WingFuselage.CruisePower = obj.Aero.CLa.Wing.CruisePower.*(1+2.15.*(Fuselage.Diameter./Wing.Span)).*(WingAreaNet./Wing.Area)+(pi.*Fuselage.Diameter.^2)./(Wing.Area.*2)+CN_alpha;
% end

%% Lift curve with flaps out
bfo = AircraftData.Flap.EtaOut*Wing.Span;
bfi = AircraftData.Flap.EtaIn*Wing.Span;
%% ratio of flapped to clean wing area 
SwfS = (bfo-bfi)/Wing.Span*(1+(1-EqWing.Taper)/(1+EqWing.Taper)*(1-(bfo+bfi)/Wing.Span));


%% Lift curve slopes DATCOM method - Landing
CLaWingCleanLnd = (2*pi*AR)/(2+sqrt(4+(AR*Aero.Beta.Landing/Aero.Eta)^2*(1+((tand(WingSweepHC)^2)/(Aero.Beta.Landing^2)))));
%% Correction of lift curve slope for landing (flapped)
% The equation used is G-19 in Torenbeek pag 537. The factor 0.78 was
% estimated using the graph in page 533, taking into account the
% presence of double/triple slotted fowler flaps. This factor has to be
% updated eventually.
AlfaratioFlapsLanding = 1.07;
Clalfasection = 2*pi*Aero.Eta;
KB = 0.72;
DfCL0DfCl0Landing = (CLaWingCleanLnd/Clalfasection)*AlfaratioFlapsLanding*KB;
cicflanding = 1/0.25 + 0.78;
cfcilanding = 1/cicflanding;
%% Lift curve slope - corrected for flaps with fixed terms (has to be revised)
Aero.CLa.Wing.Landing = CLaWingCleanLnd*(1 + (DfCL0DfCl0Landing*((1 + 0.78*AircraftData.Flap.ChordRatio)*(1 - cfcilanding*sind(Aero.FlapDeflection.Landing)^2)-1)));

%% Correction factor for fuselage -  % Torenbeek E-30 & E-33
Aero.KWB.Landing = (1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Landing)*Fuselage.Diameter^2/Wing.Area;
%% CLa of wing and fuselage Torenbeek E-30 - Landing
Aero.CLa.WingFuselage.Landing = Aero.CLa.Wing.Landing*Aero.KWB.Landing;
Aero.Cla.WingFuselage.Landing = CLaWingCleanLnd*Aero.KWB.Landing;
%% Lift curve slopes DATCOM method - Takeoff
CLaWingCleanTakeoff = (2*pi*AR)/(2+sqrt(4+(AR*Aero.Beta.Takeoff/Aero.Eta)^2*(1+((tand(WingSweepHC)^2)/(Aero.Beta.Takeoff^2)))));
%% Correction of lift curve slope for takeoff (flapped)
% The equation used is G-19 in Torenbeek pag 537. The factor 0.5 was
% estimated using the graph in page 533, taking into account the
% presence of double/triple slotted fowler flaps. This factor has to be
% updated eventually.
AlfaratioFlapsTakeoff= 1.05;
DfCL0DfCl0Takeoff = (CLaWingCleanTakeoff/Clalfasection)*AlfaratioFlapsTakeoff*KB;
cicftakeoff = 1/0.25 + 0.5;
cfcitakeoff = 1/cicftakeoff;
%% Lift curve slope corrected for flaps with fixed terms (has to be revised)
Aero.CLa.Wing.Takeoff = CLaWingCleanTakeoff*(1 + (DfCL0DfCl0Takeoff*((1 + 0.5*AircraftData.Flap.ChordRatio)*(1 - cfcitakeoff*sind(Aero.FlapDeflection.Takeoff)^2)-1)));
%% Correction factor for fuselage -  % Torenbeek E-30 & E-33
Aero.KWB.Takeoff = (1+2.15*Fuselage.Diameter/Wing.Span)*(WingAreaNet/Wing.Area) + pi/(2*Aero.CLa.Wing.Takeoff)*Fuselage.Diameter^2/Wing.Area;
%% CLa of wing and fuselage at takeoff - Torenbeek E-30
Aero.CLa.WingFuselage.Takeoff = Aero.CLa.Wing.Takeoff*Aero.KWB.Takeoff;


%% Calculation of aerodynamic centers as function of speed (Carpet plots)
%% Aerodynamic centers - speed dependent
if WingSweepHC >= 0
    % Determine the aerodynamic center of the wing
    [AC_cruise] = TBFIGE10(obj,AR,Aero.Mach.Cruise,WingSweepHC,EqWing.Taper);
    [AC_land] = TBFIGE10(obj,AR,Aero.Mach.Landing,WingSweepHC,EqWing.Taper);
    [AC_takeoff] = TBFIGE10(obj,AR,Aero.Mach.Takeoff,WingSweepHC,EqWing.Taper);
    Aero.XAC.Wing.Cruise = AC_cruise;
    Aero.XAC.Wing.Landing = AC_land;
    Aero.XAC.Wing.Takeoff = AC_takeoff;
elseif WingSweepQC < 0
    warning('This function has not been checked - M. Brown 03-2016');
    keyboard
    FlapDeflection = obj.Aero.FlapDeflection.Cruise;
    SlatDeflection = obj.Aero.SlatDeflection.Cruise;
    Mach = obj.Aero.Mach.Cruise;
    GroundEffect = 0;
    Altitude = 0;
    Symmetric = 1;
    [AC] = ACWing(obj,Altitude,GroundEffect,Symmetric,Mach,FlapDeflection,SlatDeflection);
    Aero.XAC.Wing.Cruise = abs(AC);   
end

% fuselage contribution to AC Torenbeek E-36
dF1AC_cruise = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Cruise*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_landing = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Landing*Wing.Area*MAC);        % Torenbeek E-37
dF1AC_takeoff = -(1.8*Fuselage.Diameter*Fuselage.Height*Lfn)/(Aero.CLa.WingFuselage.Takeoff*Wing.Area*MAC);        % Torenbeek E-37
dF2AC = (0.273/(1+EqWing.Taper))*((Fuselage.Diameter*MGC*(Wing.Span-Fuselage.Diameter))/(MAC^2*(Wing.Span+2.15*Fuselage.Diameter)))*tand(WingSweepQC);     % Torenbeek E-38

% AC of wing and fuselage
Aero.XAC.WingFuselage.Cruise = Aero.XAC.Wing.Cruise + dF1AC_cruise + dF2AC;
Aero.XAC.WingFuselage.Landing = Aero.XAC.Wing.Landing + dF1AC_landing + dF2AC;
Aero.XAC.WingFuselage.Takeoff = Aero.XAC.Wing.Takeoff + dF1AC_takeoff + dF2AC;

% Nacelle contribution to AC: Torenbeek E-41
% Preallocation to increase speed
XACnCruise = zeros(1,length(AircraftData.NumberOfEngines));
XACnLand = zeros(1,length(AircraftData.NumberOfEngines));
XACnTakeoff = zeros(1,length(AircraftData.NumberOfEngines));
for i = 1:AircraftData.NumberOfEngines
    XACnCruise(i) = (AircraftData.KN(i)*AircraftData.EngineDiameter(i)^2*(AircraftData.LN(i)))/(Wing.Area*MAC*Aero.CLa.WingFuselage.Cruise);              % Torenbeek E-41
    XACnLand(i) = (AircraftData.KN(i)*AircraftData.EngineDiameter(i)^2*(AircraftData.LN(i)))/(Wing.Area*MAC*Aero.CLa.WingFuselage.Landing);              % Torenbeek E-41
    XACnTakeoff(i) = (AircraftData.KN(i)*AircraftData.EngineDiameter(i)^2*(AircraftData.LN(i)))/(Wing.Area*MAC*Aero.CLa.WingFuselage.Takeoff);              % Torenbeek E-41
end
Aero.XAC.Nacelle.Cruise = sum(XACnCruise);
Aero.XAC.Nacelle.Landing = sum(XACnLand);
Aero.XAC.Nacelle.Takeoff = sum(XACnTakeoff);

% Correction for turboprop nacelle
if strcmp(obj.Aircraft.Parts.Engine1.Type,'TurboProp')
    Aero.XAC.Nacelle.Cruise = Aero.XAC.Nacelle.Cruise - 0.05*AircraftData.NumberOfBlades*AircraftData.PropDiameter^2*(LEMAC+MAC*0.25-AircraftData.PropellerX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Cruise);
    Aero.XAC.Nacelle.Landing = Aero.XAC.Nacelle.Landing - 0.05*AircraftData.NumberOfBlades*AircraftData.PropDiameter^2*(LEMAC+MAC*0.25-AircraftData.PropellerX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Landing);
    Aero.XAC.Nacelle.Takeoff = Aero.XAC.Nacelle.Takeoff - 0.05*AircraftData.NumberOfBlades*AircraftData.PropDiameter^2*(LEMAC+MAC*0.25-AircraftData.PropellerX)/(Wing.Area*MAC*Aero.CLa.WingFuselage.Takeoff);
end

% Determine the Thrust contribution to XAC: Torenbeek -- %%%%% Still needs to be decided if cruise thrust or TO 
switch AircraftData.EngineType
case 'TurboFan'
    for i = 1:AircraftData.NumberOfEngines
        % Slight inaccuracy here as T/W should be cruise thrust and weight
        XACt(i) = -Aero.ThrustWeight*(AircraftData.ZT(i))/(MAC*AircraftData.NumberOfEngines);
    end
    Aero.XAC.Thrust.Cruise = sum(XACt);
    
case 'TurboProp'
    for i = 1:AircraftData.NumberOfEngines
        XACt(i) = -Aero.PropThrustWeight.Cruise*(AircraftData.ZT(i))/(MAC);
    end
    Aero.XAC.Thrust.Cruise = sum(XACt);
end
%%%%% Update if cruise thrust used !!!
Aero.XAC.Thrust.Landing = Aero.XAC.Thrust.Cruise;
Aero.XAC.Thrust.Takeoff = Aero.XAC.Thrust.Cruise;

Aero.XAC.Aircraft.Cruise = Aero.XAC.WingFuselage.Cruise + Aero.XAC.Nacelle.Cruise + Aero.XAC.Thrust.Cruise;
Aero.XAC.Aircraft.Landing.Clean = Aero.XAC.WingFuselage.Landing + Aero.XAC.Nacelle.Landing + Aero.XAC.Thrust.Landing;
Aero.XAC.Aircraft.Takeoff.Clean = Aero.XAC.WingFuselage.Takeoff + Aero.XAC.Nacelle.Takeoff + Aero.XAC.Thrust.Takeoff;

if strcmp(AircraftData.EngineType,'TurboProp')
    Aero.XAC.Aircraft.CruisePower = Aero.XAC.WingFuselage.Cruise + Aero.XAC.Nacelle.Cruise + Aero.XAC.Thrust.Cruise;
end


%% Pitching moment with flaps
%% Pitching moment about 0.25MAC - LANDING
[Cm25_wing_flaps_Landing,CL_0_df_Landing,dCm25df] = FlapLiftMoment(obj,Wing,EqWing,Aero,AircraftData,AR,WingSweepQC,SwfS,'Landing');
% CL at zero alpha
Aero.CL0.Landing = CL_0_df_Landing;
% Pitching moment wrt aerodynamic center at zero lift for wing alone -
% DATCOM
Aero.CMac.WingAlone = Aero.CMac.WingClean.Landing;
% pitching moment of wing about AC with landing flaps, converting from
% 0.25MAC to AC Cm25_wing_flaps_Landing
%Aero.CMac.DeltaFlaps.Landing = dCm25df - (Aero.CL.Landing)*(0.25-Aero.XAC.Aircraft.Landing.Clean);
%Aero.CMac.WingFlaps.Landing = Cm25_wing_flaps_Landing-(Aero.CL.Landing)*(0.25-Aero.XAC.Aircraft.Landing.Clean);
% Pitching moment around 0.25MAC at landing
Aero.CMac.DeltaFlaps.Landing = dCm25df - (Aero.CL.Landing)*(0.25-Aero.XAC.Aircraft.Landing.Clean);
Aero.CMC4.Landing = Cm25_wing_flaps_Landing;

% addition to pitching moment caused by fuselage E-36
Aero.CMac.Fuselage.Landing = -1.8*(1-(2.5*Fuselage.Diameter/Fuselage.Length))*((pi*Fuselage.Height*Fuselage.Diameter*Fuselage.Length)/(4*Wing.Area*MAC))*((Aero.CL0.Landing)/(Aero.CLa.WingFuselage.Landing));
% total aircraft pitcing moment
Aero.CMac.Aircraft.Landing = Aero.CMac.WingAlone + Aero.CMac.DeltaFlaps.Landing + Aero.CMac.Fuselage.Landing + Aero.CMac.Nacelle;

%% Pitching moment about 0.25MAC - TAKEOFF
[Cm25_wing_flaps_Takeoff,CL_0_df_Takeoff,dCm25df] = FlapLiftMoment(obj,Wing,EqWing,Aero,AircraftData,AR,WingSweepQC,SwfS,'Takeoff');

WingIncidence = Wing.Twists(1);
% determining the CL of the wing while aircraft is level on runway at rotation speed (wing incidence assumed to give angle of wing relative to airflow)
Aero.CL.Rotation.Takeoff = CL_0_df_Takeoff + Aero.CLa.WingFuselage.Takeoff*deg2rad(WingIncidence);
% pitching moment about 0.25MAC at takeoff  
Aero.CMC4.Takeoff = Cm25_wing_flaps_Takeoff;

%% Horizontal tail (Canard) lift curve slope

%Determine the tail lift slope for the conventional and three-surface aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
        strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
        strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    TailSweepHC = Tail.Sweeps(0.5);
    % prandtl corrections
    Aero.Beta.Tail.Cruise = sqrt(1-(Aero.VhV*Aero.Mach.Cruise)^2);
    Aero.Beta.Tail.Takeoff = sqrt(1-(Aero.VhV*Aero.Mach.Takeoff)^2);
    % Datcom lift slope - The sweep is hardcoded because nothing comes out
    % of Tail structure (empty field for sweep)
    Aero.CLa.Tail.Cruise = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.Cruise/Aero.Eta)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Cruise^2)))));
    Aero.CLa.Tail.Takeoff = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.Takeoff/Aero.Eta)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Takeoff^2)))));

    % tail lift curve for turbo prop effects
    if strcmp(AircraftData.EngineType,'TurboProp')
        Aero.Beta.Tail.CruisePower = sqrt(1-(Aero.VhVPower.Cruise*Aero.Mach.Cruise)^2);
        Aero.CLa.Tail.CruisePower = (2*pi*TailAspectRatio)/(2+sqrt(4+(TailAspectRatio*Aero.Beta.Tail.CruisePower/Aero.Eta)^2*(1+((tand(TailSweepHC)^2)/(Aero.Beta.Tail.Cruise^2)))));
    end
    
end

%Determine the canard lift slope canard and three-surface aircraft
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
        strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    Canard = obj.Aircraft.findPart('Canard');
    CanardAspectRatio = Canard.Span^2/Canard.Area;
    CanardSweepHC = Canard.Sweeps(0.5);
    Aero.Beta.Canard.Cruise = sqrt(1-(Aero.VcV*Aero.Mach.Cruise)^2);
    Aero.CLa.Canard.Cruise = (2*pi*CanardAspectRatio)/(2+sqrt(4+(CanardAspectRatio*Aero.Beta.Canard.Cruise/Aero.Eta)^2*(1+((tand(CanardSweepHC)^2)/(Aero.Beta.Canard.Cruise^2)))));
end
end





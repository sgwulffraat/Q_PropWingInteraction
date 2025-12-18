function [Output] = TailObjectiveDUUC2(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,Iteration)
%% Function Description
% This function determines the optimal wing location for the DUUC
% The wing position is determined by longitudinal stability.

% The physicis is copied from TailObjective.m

% Nick van den Dungen (2016)

%% Updated Wing Position

% Required parts
Wing = obj.Aircraft.findPart('MainWing');
MainGear = obj.Aircraft.findPart('landinggear');

% Determine the location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);

% determine how much the wing has been shifted from its original location
WingShift = WingApex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;

% Determine the tail moment arm
tMAC = obj.Aircraft.Parts.Engine1.Nacelle.Section.Chord;
tLEMAC = obj.Aircraft.Parts.Engine1.Nacelle.Position(1);
[Lh, ~] = GeometryEstimation.getTailArm(obj, WingApex);
    
EqWing = Wing.equivalentWing; 
WingSweepQC = EqWing.Sweep(0.25)/57.3;

%% Determine the aerodynamic parameters required based upon current wing position
Aero = StabilityAero(obj,WingApex,Aero,AircraftData);
HTdata  = GeometryEstimation.getHTailEffectiveness(obj, 'Design', WingApex);

%% Free Stream Conditions
Velocity.Cruise.WingFuselage    = Aero.SpeedOfSound.Cruise * Aero.Mach.Cruise;
Velocity.Cruise.Tail            = Velocity.Cruise.WingFuselage*Aero.VhV;
Velocity.Stall.WingFuselage     = Aero.Velocity.VS.Landing;
Velocity.Stall.Tail             = Velocity.Stall.WingFuselage*Aero.VhV;

%% Area Ratio

AreaRatioDes = AircraftData.AreaRatioDes;

%% Stability limits

% neutral point limit: Third year aerospace systems slides on stability
switch AircraftData.EngineLocation
    case 'Main Wing'
%        StickFixedNP = (Aero.XAC.Aircraft.Cruise + (CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - DEHDA) * AreaRatio * (Lh / MAC) * Aero.VhV^2))'; 
       FactorSFNP =    Aero.CLa.WingFuselage.Cruise   * 0.5 * Aero.Density.Cruise * Velocity.Cruise.WingFuselage^2 * AircraftData.WingArea + ...
             (1-DEHDA)*Aero.CLa.Tail.Cruise           * 0.5 * Aero.Density.Cruise * Velocity.Cruise.Tail^2         * AircraftData.TailArea;
       StickFixedNP  = Aero.XAC.Aircraft.Cruise.Clean * Aero.CLa.WingFuselage.Cruise   * 0.5 * Aero.Density.Cruise * Velocity.Cruise.WingFuselage^2 * AircraftData.WingArea / FactorSFNP + ...
                       Aero.XAC.Tail * (1-DEHDA)      * Aero.CLa.Tail.Cruise           * 0.5 * Aero.Density.Cruise * Velocity.Cruise.Tail^2         * AircraftData.TailArea / FactorSFNP;
    case 'Fuselage'
        % if the engines are mounted at the rear of the fuselage the factor (1-de/da) must be reduced by 10% - Torrenbeek pg 482
       FactorSFNP =    Aero.CLa.WingFuselage.Cruise  * 0.5 * Aero.Density.Cruise * Velocity.Cruise.WingFuselage^2 * AircraftData.WingArea + ...
       (0.9*(1-DEHDA))*Aero.CLa.Tail.Cruise          * 0.5 * Aero.Density.Cruise * Velocity.Cruise.Tail^2         * AircraftData.TailArea;
       StickFixedNP =  Aero.XAC.Aircraft.Cruise.Clean      * Aero.CLa.WingFuselage.Cruise   * 0.5 * Aero.Density.Cruise * Velocity.Cruise.WingFuselage^2 * AircraftData.WingArea / FactorSFNP + ...
                       Aero.XAC.Tail * (0.9*(1-DEHDA))     * Aero.CLa.Tail.Cruise           * 0.5 * Aero.Density.Cruise * Velocity.Cruise.Tail^2         * AircraftData.TailArea / FactorSFNP;
end

% -- CONVENTIONAL METHOD --
switch AircraftData.EngineLocation
    case 'Main Wing'
       StickFixedNP = Aero.XAC.Aircraft.Cruise.Clean + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise) * (1 - DEHDA) * (AircraftData.TailArea/AircraftData.WingArea) * (Lh / MAC) * Aero.VhV^2; 
    case 'Fuselage'
        % if the engines are mounted at the rear of the fuselage the factor (1-de/da) must be reduced by 10% - Torrenbeek pg 482
        StickFixedNP = Aero.XAC.Aircraft.Cruise.Clean + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)* (0.9*(1 - DEHDA)) * (AircraftData.TailArea/AircraftData.WingArea) * (Lh / MAC) * Aero.VhV^2;
end

% Adding the stability margin
StickFixedNPSM = StickFixedNP - Aero.SM;

% maneuvre point limit: Torenbeek - CURRENTLY NOT USED!!!
% StickFixedMP = StickFixedNPSM + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lh^2*CLa.Tail.Cruise)/(AircraftData.WeightResults.HarmonicMission.MTOM*MAC));

%% Control limits - Torenbeek Page 324
%% Control Stall
% Since the flaps are not sized in the Initiator, the approximation on page
% 324 is used to compute the ratio between pitching moment at quarter chord
% and maximul lift coefficient.
%Aero.Cm4toDfCLmax = -0.445;                                                  %For double slotted Fowler flaps
Aero.Cm4toCLmax.Landing = Aero.CMC4.Landing/(Aero.CL.Landing);                                                 % Aero.Cm4toDfCLmax*(1 - (1.5*cos(WingSweepQC))/Aero.CL.Landing); 
%ControlStall = (AreaRatio*(Lh/MAC)*((Aero.VhV^2*Aero.CLh)/Aero.CL.Landing)) + 0.25 - Aero.Cm4toCLmax.Landing;
FactorCS =  Aero.CL.Landing  * 0.5 * Aero.Density.SeaLevel * Velocity.Stall.WingFuselage^2 * AircraftData.WingArea + ...
            Aero.CLh.Landing * 0.5 * Aero.Density.SeaLevel * Velocity.Stall.Tail^2         * AircraftData.TailArea;
ControlStall = (Aero.XAC.Aircraft.Landing.Clean * Aero.CL.Landing  * 0.5 * Aero.Density.SeaLevel * Velocity.Stall.WingFuselage^2 * AircraftData.WingArea + ...
                Aero.XAC.Tail                   * Aero.CLh.Landing * 0.5 * Aero.Density.SeaLevel * Velocity.Stall.Tail^2         * AircraftData.TailArea - ...
                Aero.CMac.Aircraft.Landing                         * 0.5 * Aero.Density.SeaLevel * Velocity.Stall.WingFuselage^2 * AircraftData.WingArea) / FactorCS;

% -- CONVENTIONAL METHOD --
ControlStall = Aero.XAC.Aircraft.Landing.Clean - (Aero.CMac.Aircraft.Landing/(Aero.CL.Landing))+...
               (Aero.CLh.Landing/(Aero.CL.Landing))*(AircraftData.TailArea/AircraftData.WingArea)*(Lh/MAC)*(Velocity.Stall.Tail/Velocity.Stall.WingFuselage)^2;        
               
%% Take-off rotation - Torenbeek pag 325

%Control authority required to take-off at a determined angular speed
Aero.Cm4toCLmax.Takeoff = Aero.CMC4.Takeoff/(Aero.CL.Takeoff);                                                 %Aero.Cm4toDfCLmax*(1 - (1.5*cos(WingSweepQC))/Aero.CL.Takeoff); 
Aero.Etah.Takeoff = (((tLEMAC + 0.25*tMAC-LEMAC(1))-(MainGear{1,1}.Position(1)+WingShift-LEMAC(1)))/(Lh))*Aero.VhV^2;
Aero.Etaqh.Takeoff = 1 + (Aero.CLa.Tail.Takeoff/Aero.CLh.Takeoff)*((AircraftData.PitchRate.Takeoff*((tLEMAC + 0.25*tMAC-LEMAC(1))-(MainGear{1,1}.Position(1)+WingShift-LEMAC(1))))/(Aero.Velocity.VR.Takeoff));
% ControlTakeoffRotation = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2*(AircraftData.AreaRatio.*(Lh/MAC)*...
%                          ((Aero.Etah.Takeoff*Aero.Etaqh.Takeoff*Aero.CLh)/Aero.CL.Takeoff)-Aero.Cm4toCLmax.Takeoff-...
%                          (Aero.CL.Rotation.Takeoff/Aero.CLh)*(((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-0.25))+...
%                          ((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-((AircraftData.ZT(1)*Aero.ThrustWeight)/MAC);
% ControlTakeoffRotationOLD = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2*(((Aero.Etah.Takeoff*Aero.Etaqh.Takeoff*Aero.CLh)/(Aero.CL.Takeoff))*...
%                          ((AreaRatio.*(Lh/MAC))-(Aero.CL.Rotation.Takeoff/Aero.CLh)*...
%                          (((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-0.25))-...
%                           Aero.Cm4toCLmax.Takeoff)+...
%                           ((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-((AircraftData.ZT(1)*Aero.ThrustWeight)/MAC);
                      
% JYB derivation 
% (Based on Torenbeek's components, rewritten to x_cg = function(Sh/S)
Xac = WingShift + LEMAC(1)+MAC*0.25; % AC of wing only, which excludes fuselage+nacelle shift of AC
Xg = WingShift + MainGear{1,1}.Position(1);
Xh = Lh+Xac;
VsVr2 = (Aero.Velocity.VS.Takeoff/Aero.Velocity.VR.Takeoff)^2;
Cm = Aero.CMC4.Takeoff; % Only the wing component, fuselage+nacelle (not thrust) are also relevant
Clh_star = Aero.CLh.Takeoff + Aero.CLa.Tail.Takeoff * AircraftData.PitchRate.Takeoff*(Xh-Xg)/Aero.Velocity.VR.Takeoff;
ControlTakeoffRotation = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
                        + Clh_star*(Xh-Xg)*AreaRatioDes*Aero.VhV^2 ...  moment from tail lift (including upwash due to pitch rate)
                        + Aero.CL.Takeoff*VsVr2*(Xg-(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used), includes thrust vectoring
                        - Cm*MAC) ... moment from pitching moment
                        / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
                        - LEMAC(1)) ...  subtract MAC location
                        / MAC; % Normalize with MAC
                    
% -- OEI condition -- 
if strcmp(obj.Aircraft.Type, 'DUUC') 
    Clh_starOEI = Aero.CLh.TakeoffOEI + Aero.CLa.Tail.TakeoffOEI * AircraftData.PitchRate.Takeoff*(Xh-Xg)/Aero.Velocity.VR.Takeoff;
    ControlTakeoffRotationOEI = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
                            + Clh_starOEI*(Xh-Xg)*AreaRatioDes*Aero.VhV^2 ...  moment from tail lift (including upwash due to pitch rate)
                            + 0.5*Aero.CL.Takeoff*VsVr2*(Xg-(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used)
                            - Cm*MAC) ... moment from pitching moment
                            / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
                            - LEMAC(1)) ...  subtract MAC location
                            / MAC; % Normalize with MAC      
else
    ControlTakeoffRotationOEI = 0;
end
    
% ControlTakeoffRotation = (1.1025)^2*((MAC/((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))-(AircraftData.ZT(1)*Aero.ThrustWeight)))*...
%                          (((AreaRatio.*(Lh/MAC)-(Aero.CL.Rotation.Takeoff/Aero.CLh))*...
%                          (((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-0.25))*((Aero.Etah.Takeoff*Aero.Etaqh.Takeoff*Aero.CLh)/Aero.CL.Takeoff))-...
%                          Aero.Cm4toCLmax.Takeoff



% % Nick van den Dungen Derivation incl Thrust Vectoring
% ControlTakeoffRotation =    - Cm                * 0.5 * Aero.Density.SeaLevel * Aero.Velocity.VR.Takeoff * AircraftData.WingArea * MAC... % Moment from pitching moment around aerodynamic center
%                             + Aero.CL.Takeoff   * 0.5 * Aero.Density.SeaLevel * Aero.Velocity.VR.Takeoff * AircraftData.WingArea * ... % Moment due to wing lift
%                             - AircraftData.WeightResults.HarmonicMission.MTOM * 




%% CG Locations
% Find the right CG locations, corresponding to the current wing location
if ~Iteration
    j = find(AircraftData.WingApexFit == WingApex);
    CGminX = AircraftData.CGminX(j);
    CGmaxX = AircraftData.CGmaxX(j);
    OEM_XCG_LEMAC = AircraftData.OEM_XCG_LEMAC(j);
else
    CGminX = interp1(AircraftData.WingApexFit, AircraftData.CGminX, WingApex);
    CGmaxX = interp1(AircraftData.WingApexFit, AircraftData.CGmaxX, WingApex);
    OEM_XCG_LEMAC = interp1(AircraftData.WingApexFit, AircraftData.OEM_XCG_LEMAC, WingApex);
end

% Get CG location normalized with (x-LEMAC)/MAC
CGmin  = (CGminX-LEMAC)/AircraftData.MAC;
CGmax  = (CGmaxX-LEMAC)/AircraftData.MAC;

    %% Output Parameters
    Output.WingApex                 = WingApex;
    Output.MainWingXLocation        = WingApex./AircraftData.FuselageLength;
    Output.LEMAC                    = LEMAC;
    Output.CGminX                   = CGminX;
    Output.CGmaxX                   = CGmaxX;
    Output.CGmin                    = CGmin;
    Output.CGmax                    = CGmax;
    Output.HTeffActual              = HTdata.HTailEffectiveness;
    Output.StickFixedNP             = StickFixedNP;
    Output.StickFixedNPSM           = StickFixedNPSM;
    Output.ControlStall             = ControlStall;
    Output.ControlTakeoffRotation   = ControlTakeoffRotation;
    Output.ControlTakeoffRotationOEI = ControlTakeoffRotationOEI;
    Output.AreaRatio                = AreaRatioDes;
    Output.TailArea                 = AircraftData.TailArea;
%     Output.NacelleAspectRatio       = obj.Controller.Settings.nacelleaspectratio;
    Output.CLa.Tail                 = Aero.CLa.Tail;


%% Trim Diagram Entries

if Iteration
    
    TailSize = AircraftData.AreaRatioDes;
    
    % Landing
    CM.Landing.CGmin    = Aero.CMac.Aircraft.Landing + Aero.CL.Landing * ( CGmin - Aero.XAC.Aircraft.Landing.Clean );
    CM.Landing.CGmax    = Aero.CMac.Aircraft.Landing + Aero.CL.Landing * ( CGmax - Aero.XAC.Aircraft.Landing.Clean );
    CM.Landing.ZeroLift = Aero.CMac.Aircraft.Landing;
    CLh.Landing.CGmin   = CM.Landing.CGmin/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Landing.CGmax   = CM.Landing.CGmax/(Aero.VhV^2 * TailSize * Lh/MAC);
    Clh.Landing.ZeroLift= CM.Landing.ZeroLift/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Landing.Limit   = [-Aero.CLh.Landing Aero.CLh.Landing];   
    
    % Takeoff - Moments are taken wrt the landing gear
%     CM.Takeoff.CGmin    = Cm ...% Moment component of the wing 
%                         + Aero.CL.Takeoff*(CGmin - Aero.XAC.Aircraft.Takeoff.Clean)... % Moment component of the tail-less aircraft
%                         + (Aero.CL.Takeoff*VsVr2*Aero.ThrustWeight*AircraftData.ZT(1)/MAC)/(Aero.CL.Takeoff*VsVr2); % Moment component of the engine thrust
%     CM.Takeoff.CGmax    = Cm ...% Moment component of the wing 
%                         + Aero.CL.Takeoff*(CGmax - Aero.XAC.Aircraft.Takeoff.Clean)... % Moment component of the tail-less aircraft
%                         + (Aero.CL.Takeoff*VsVr2*Aero.ThrustWeight*AircraftData.ZT(1)/MAC)/(Aero.CL.Takeoff*VsVr2); % Moment component of the engine thrust
    CM.Takeoff.CGmin    = Cm...% Moment component around the aerodynamic center
                        + Aero.CL.Takeoff*VsVr2*(CGmin+LEMAC(1)/MAC)... % Moment component of the aircraft mass
                        - Aero.CL.Takeoff*(Xac-Xg)/MAC... % Momoment component of the wing
                        - Aero.CL.Takeoff*VsVr2*(Xg-(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))/MAC; %moment thrust offset (CLmax because T/W is used)
    CM.Takeoff.CGmax    = Cm...% Moment component around the aerodynamic center
                        + Aero.CL.Takeoff*VsVr2*(CGmax+LEMAC(1)/MAC)... % Moment component of the aircraft mass
                        - Aero.CL.Takeoff*(Xac-Xg)/MAC... % Momoment component of the wing
                        - Aero.CL.Takeoff*VsVr2*(Xg-(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))/MAC; %moment thrust offset (CLmax because T/W is used)
    CM.Takeoff.ZeroLift = Cm;
    % Required tail lift
    CLh.Takeoff.CGmin   = CM.Takeoff.CGmin/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.Takeoff.CGmax   = CM.Takeoff.CGmax/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.Takeoff.ZeroLift= CM.Takeoff.ZeroLift/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.Takeoff.Limit   = [-Aero.CLh.Takeoff Aero.CLh.Takeoff];     

    % Takeoff OEI
    CM.TakeoffOEI.CGmin     = Cm...% Moment component around the aerodynamic center
                            + Aero.CL.Takeoff*VsVr2*(CGmin+LEMAC(1)/MAC)... % Moment component of the aircraft mass
                            - Aero.CL.Takeoff*(Xac-Xg)/MAC... % Momoment component of the wing
                            - Aero.CL.Takeoff*VsVr2*(Xg-0.5*(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))/MAC; %moment thrust offset (CLmax because T/W is used)
    CM.TakeoffOEI.CGmax     = Cm...% Moment component around the aerodynamic center
                            + Aero.CL.Takeoff*VsVr2*(CGmax+LEMAC(1)/MAC)... % Moment component of the aircraft mass
                            - Aero.CL.Takeoff*(Xac-Xg)/MAC... % Momoment component of the wing
                            - Aero.CL.Takeoff*VsVr2*(Xg-0.5*(1-Aero.ThrustVectoringDeltaCL)*Aero.ThrustWeight*AircraftData.ZT(1))/MAC; %moment thrust offset (CLmax because T/W is used)
    CM.TakeoffOEI.ZeroLift  = Cm;
    
    % Required tail lift
    CLh.TakeoffOEI.CGmin    = CM.TakeoffOEI.CGmin/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.TakeoffOEI.CGmax    = CM.TakeoffOEI.CGmax/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.TakeoffOEI.ZeroLift = CM.TakeoffOEI.ZeroLift/((Xh-Xg)/MAC*AreaRatioDes*Aero.VhV^2);
    CLh.TakeoffOEI.Limit    = [-Aero.CLh.Takeoff Aero.CLh.Takeoff];     
    
    % Cruise
    CM.Cruise.CGmin     = Aero.CMac.Aircraft.Cruise + Aero.CL.Clean * ( CGmin - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.CGmax     = Aero.CMac.Aircraft.Cruise + Aero.CL.Clean * ( CGmax - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.ZeroLift  = Aero.CMac.Aircraft.Cruise;
    CLh.Cruise.CGmin    = CM.Cruise.CGmin/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Cruise.CGmax    = CM.Cruise.CGmax/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Cruise.ZeroLift = CM.Cruise.ZeroLift/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Cruise.Limit    = [-Aero.CLh.Cruise Aero.CLh.Cruise];    

    % Tail Limits
    CLh.min = min([CLh.Landing.Limit CLh.Takeoff.Limit CLh.TakeoffOEI.Limit CLh.Cruise.Limit]);
    CLh.max = max([CLh.Landing.Limit CLh.Takeoff.Limit CLh.TakeoffOEI.Limit CLh.Cruise.Limit]);
    
    % Store results in Output
    Output.TrimDiagramResults.Cm_tail_off = CM;
    Output.TrimDiagramResults.CLh = CLh;      
   
%% Trim Diagram Plot
    fig_TrimDiagram = obj.Controller.getFigure(93);
    set(fig_TrimDiagram,'Name','Trim Diagram');
    clf
    
    hold on
    grid on
    % Axis definition
    ax1 = gca; % current axes
    ax1.XColor = 'k';
    ax1.YColor = 'k';
    ax1_pos = ax1.Position; % position of first axes
    % Landing Moments
    plot([Aero.CMac.Aircraft.Landing CM.Landing.CGmin], [0 Aero.CL.Landing], 'g^-', 'LineWidth', 1.5, 'DisplayName', 'Landing (full flaps, fwd cg)');
    plot([Aero.CMac.Aircraft.Landing CM.Landing.CGmax], [0 Aero.CL.Landing], 'gs-', 'LineWidth', 1.5, 'DisplayName', 'Landing (full flaps, aft cg)');
    plot([CM.Landing.CGmin CM.Landing.CGmax], [Aero.CL.Landing Aero.CL.Landing], 'g--', 'LineWidth', 1.5, 'DisplayName' , 'Landing flap setting');
    % Takeoff Moments
    plot([Aero.CMac.Aircraft.Takeoff CM.Takeoff.CGmin], [0 Aero.CL.Takeoff], 'b^-', 'LineWidth', 1.5, 'DisplayName', 'Takeoff (takeoff flaps, fwd cg)');
    plot([Aero.CMac.Aircraft.Takeoff CM.Takeoff.CGmax], [0 Aero.CL.Takeoff], 'bs-', 'LineWidth', 1.5, 'DisplayName', 'Takeoff (takeoff flaps, aft cg)');
    plot([CM.Takeoff.CGmin CM.Takeoff.CGmax], [Aero.CL.Takeoff Aero.CL.Takeoff], 'b--', 'LineWidth', 1.5, 'DisplayName', 'Takeoff flap setting');  
    % Takeoff OEI Moments
    plot([Aero.CMac.Aircraft.Takeoff CM.TakeoffOEI.CGmin], [0 Aero.CL.Takeoff], 'c^-', 'LineWidth', 1.5, 'DisplayName', 'Takeoff OEI (takeoff flaps, fwd cg)');
    plot([Aero.CMac.Aircraft.Takeoff CM.TakeoffOEI.CGmax], [0 Aero.CL.Takeoff], 'cs-', 'LineWidth', 1.5, 'DisplayName', 'Takeoff OEI (takeoff flaps, aft cg)');
    plot([CM.TakeoffOEI.CGmin CM.TakeoffOEI.CGmax], [Aero.CL.Takeoff Aero.CL.Takeoff], 'c--', 'LineWidth', 1.5, 'DisplayName', 'Takeoff flap setting');  
    % Cruise Moments
    plot([Aero.CMac.Aircraft.Cruise CM.Cruise.CGmin], [0 Aero.CL.Clean], 'r^-', 'LineWidth', 1.5, 'DisplayName', 'Cruise (clean wing, fwd cg)');
    plot([Aero.CMac.Aircraft.Cruise CM.Cruise.CGmax], [0 Aero.CL.Clean], 'rs-', 'LineWidth', 1.5, 'DisplayName', 'Cruise (clean wing, aft cg)');
    plot([CM.Cruise.CGmin CM.Cruise.CGmax], [Aero.CL.Clean Aero.CL.Clean], 'r--', 'LineWidth', 1.5, 'DisplayName' , 'Clean wing');
    % Axis 1 lable
    xlabel('C_{m_{Tail-Off}} [-]');
    ylabel('C_{L_{Tail-Off}} [-]') 

    % Axis 2 lable
    hold on
    ax2 = axes('Position',ax1_pos,...
    'XAxisLocation','top',...
    'YAxisLocation','right',...
    'Color','none');
    ax2.XColor = 'k';
    ax2.YColor = 'k';
    % Determine the ratio of the CLh x-axis wrt to the Cmcg x-axis.
    % NOTE that for instance, the CM.Landing.CGmin on the x1-axis should
    % correspond to CLh.Landing.CGmin on the x2-axis
    ax2XlimMax = CLh.Landing.CGmin*max(ax1.XLim)/CM.Landing.CGmin;
    ax2XlimMin = CLh.Landing.CGmin*min(ax1.XLim)/CM.Landing.CGmin;
    ax2.XLim = [ax2XlimMin ax2XlimMax];
    ax2.YLim = ax1.YLim;
    % Tail Lift Limits
%     % Landing
%     line([CLh.Landing.CGmin CLh.Landing.CGmin], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1, 'Color', 'g', 'DisplayName', 'Tail Lift Landing CGmin')    
%     line([CLh.Landing.CGmax CLh.Landing.CGmax], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'g', 'DisplayName', 'Tail Lift Landing CGmax')    
%     % Takeoff
%     line([CLh.Takeoff.CGmin CLh.Takeoff.CGmin], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1,'Color', 'b', 'DisplayName', 'Tail Lift Takeoff CGmin')    
%     line([CLh.Takeoff.CGmax CLh.Takeoff.CGmax], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'b', 'DisplayName', 'Tail Lift Takeoff CGmax')    
%     % Cruise
%     line([CLh.Cruise.CGmin CLh.Cruise.CGmin], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1,'Color', 'r', 'DisplayName', 'Tail Lift Cruise CGmin')    
%     line([CLh.Cruise.CGmax CLh.Cruise.CGmax], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'r', 'DisplayName', 'Tail Lift Cruise CGmax')    
    % Limits
    if strcmp(obj.Aircraft.Type, 'DUUC')
        line(-[Aero.CLh.Idle Aero.CLh.Idle], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1.5,'Color', 'k', 'DisplayName', 'Tail Lift Min Limit (Power-Off)') 
        line([Aero.CLh.Idle Aero.CLh.Idle], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1.5,'Color', 'k', 'DisplayName', 'Tail Lift Max Limit (Power-Off)') 
        line(-[Aero.CLh.MaxThrust Aero.CLh.MaxThrust], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1.5,'Color', 'm', 'DisplayName', 'Tail Lift Min Limit (Max Power)') 
        line([Aero.CLh.MaxThrust Aero.CLh.MaxThrust], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1.5,'Color', 'm', 'DisplayName', 'Tail Lift Max Limit (Max Power)') 
    else      
        line([CLh.min CLh.min], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1.5,'Color', 'k', 'DisplayName', 'Tail Lift Min Limit') 
        line([CLh.max CLh.max], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1.5,'Color', 'k', 'DisplayName', 'Tail Lift Max Limit') 
    end
    
    xlabel('C_{L_{H}} [-]')
    vec_pos = get(get(gca, 'XLabel'), 'Position');
    set(get(gca, 'XLabel'), 'Position', vec_pos + [0 -0.05 0]);
    legend(ax1,'show','Location','SouthEast');
    legend(ax2,'show','Location','NorthEast');
    hold off
 

end

end % Eng of TailObjectiveDUUC.m


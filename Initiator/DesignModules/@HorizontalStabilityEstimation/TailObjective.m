function [Output] = TailObjective(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,DrawPlot)
%% This is the objective function for the optimisation of the tail area and 
% wing positioning. It determines the required tail area for the optimiser 
% chosen wing position. The area is determined by longitudinal stability,
% control at stall and takeoff rotation requirements.
% The methods show a power-off and power-on approach to build on the
% propeller power on effects. For the turbofan aircraft this should not
% limit the applicabiltiy of this objective.

% Additionally landing flare and maneuvering should be considered, however 
% no reliably accurate method could be found/implemented to do this. 
% As such this is left for FUTURE WORK

% Written by: Malcom Brown - 2016
% Modified by: Tom Schouten - 2018

%% Determine the aerodynamic parameters required based upon current wing position
Aero = StabilityAero(obj,WingApex,Aero,AircraftData);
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
% CG min and max values at current wing position based on fits made 
% during CG analysis with shifted wing giving current CG shift
CGminX = polyval(AircraftData.CGfit{1},WingApex)*ones(1,AircraftData.DataPoints);
CGmaxX = polyval(AircraftData.CGfit{2},WingApex)*ones(1,AircraftData.DataPoints);
disp(['CG Limits are ' num2str(CGminX(1)) ' and ' num2str(CGmaxX(1))]);

%% Tail properties

% Obtain the required parts
Tail = obj.Aircraft.findPart('HorizontalTail');
% Determine the tail moment arm
if (strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1) && ~strcmp(AircraftData.EngineType(1),'DuctedFan')


    % Obtain the MAC and LEMAC of the tail
    [tMAC,tLEMAC] = Tail.meanAeroChord;
    tLEMAC = tLEMAC(1);
        
    % Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
    Lh = (tLEMAC + 0.25*tMAC) - (LEMAC + 0.25*MAC);      
    
elseif strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    
    % DUUC Tail arm
    tMAC = obj.Aircraft.Parts.Engine1.Nacelle.Section.Chord;
    tLEMAC = obj.Aircraft.Parts.Engine1.Nacelle.Position(1);
    [Lh, ~] = GeometryEstimation.getTailArm(obj, WingApex);
end  

%% Area Ratio
% In case of ducted fans, the area ratio of the "horizontal stabilizer" is
% already fixed. 

AreaRatio = AircraftData.AreaRatio;
% if strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))  
%     AreaRatioDes = AircraftData.AreaRatioDes;
% end

%% Collect downwash gradients
% %downwash sanity check for order of magnitude
% EqWing = equivalentWing(Wing);      
% r = Lh*2/Wing.Span;
% %approximately
% m_tv = (Tail.Position(3)-Wing.Position(3))*2/Wing.Span;
% Keps_gamma = (0.1124 + 0.1265*deg2rad(EqWing.SweepLE(1))+0.1766*deg2rad(EqWing.SweepLE(1))^2)/r^2 + 0.1024/r + 2;
% Keps_gamma0= 0.1124/r^2 + 0.1024/r + 2;
% 
% depsdalpha = (Keps_gamma/Keps_gamma0)*((r/r^2+m_tv^2)*(0.4876/(sqrt(r^2+0.6319+m_tv^2)))+(1+(r^2/(r^2+0.7915+5.0734*m_tv^2))^0.3113)*(1-sqrt(m_tv^2/(1+m_tv^2))))*(Aero.CLa.Wing.Cruise/(pi*EqWing.AR));

switch AircraftData.EngineType(1)
    case 'TurboProp'
        DEHDAin = DEHDA;
        clear DEHDA
        DEHDA.Cruise    = Aero.Prop.Slip.DAHDA.Cruise;
        DEHDA.Landing   = Aero.Prop.Slip.DAHDA.Landing;
        DEHDA.Takeoff   = Aero.Prop.Slip.DAHDA.Takeoff;
    otherwise
        DEHDAin = DEHDA;
        clear DEHDA
        DEHDA.Cruise    = DEHDAin;
        DEHDA.Landing   = DEHDAin;
        DEHDA.Takeoff   = DEHDAin;
end

%% Total aircraft lift gradients
if strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    fTail = AircraftData.AreaRatioDes;
else
    fTail = Tail.Area/Wing.Area;
end

% Power-off
%Aero.CLa.Aircraft.Cruise  = Aero.CLa.WingFuselage.Cruise  + Aero.CLa.Tail.Cruise*fTail*Aero.VhV^2*(1-DEHDA.Cruise);
%Aero.CLa.Aircraft.Landing = Aero.CLa.WingFuselage.Landing + Aero.CLa.Tail.Landing*fTail*Aero.VhV^2*(1-DEHDA.Landing);
%Aero.CLa.Aircraft.Takeoff = Aero.CLa.WingFuselage.Takeoff + Aero.CLa.Tail.Takeoff*fTail*Aero.VhV^2*(1-DEHDA.Takeoff);
% Power-on
%Aero.CLa.Aircraft.CruisePower  = Aero.CLa.WingFuselage.CruisePower  + Aero.CLa.Tail.CruisePower*fTail*Aero.VhVPower.Cruise^2*(1-DEHDA.Cruise);
%Aero.CLa.Aircraft.LandingPower = Aero.CLa.WingFuselage.LandingPower + Aero.CLa.Tail.LandingPower*fTail*Aero.VhVPower.Landing^2*(1-DEHDA.Landing);
%Aero.CLa.Aircraft.TakeoffPower = Aero.CLa.WingFuselage.TakeoffPower + Aero.CLa.Tail.TakeoffPower*fTail*Aero.VhVPower.Takeoff^2*(1-DEHDA.Takeoff);
% 
% %Neutral point calculation
% Aero.XNP.Roelof     =   Aero.XAC.WingFuselage.Cruise*(Aero.CLa.WingFuselage.Cruise/Aero.CLa.Aircraft.Cruise) + ...
%                         (Aero.CLa.Tail.Cruise/Aero.CLa.Aircraft.Cruise)*Lh/MAC*fTail*(1-DEHDA.Cruise);
% Aero.XNP.Cruise  = Aero.XAC.Aircraft.Cruise.Clean  + (Aero.CLa.Tail.Cruise/Aero.CLa.Aircraft.Cruise)*Lh/MAC*fTail*(1-DEHDA.Cruise);
% Aero.XNP.Landing = Aero.XAC.Aircraft.Landing.Clean + (Aero.CLa.Tail.Landing/Aero.CLa.Aircraft.Landing)*Lh/MAC*fTail*(1-DEHDA.Landing);
% Aero.XNP.Takeoff = Aero.XAC.Aircraft.Takeoff.Clean + (Aero.CLa.Tail.Takeoff/Aero.CLa.Aircraft.Takeoff)*Lh/MAC*fTail*(1-DEHDA.Takeoff);
% Aero.XNP.CruisePower  = Aero.XAC.Aircraft.CruisePower  + (Aero.CLa.Tail.CruisePower/Aero.CLa.Aircraft.CruisePower)*Lh/MAC*fTail*(1-DEHDA.Cruise);
% Aero.XNP.LandingPower = Aero.XAC.Aircraft.LandingPower + (Aero.CLa.Tail.LandingPower/Aero.CLa.Aircraft.LandingPower)*Lh/MAC*fTail*(1-DEHDA.Landing);
% Aero.XNP.TakeoffPower = Aero.XAC.Aircraft.TakeoffPower + (Aero.CLa.Tail.TakeoffPower/Aero.CLa.Aircraft.TakeoffPower)*Lh/MAC*fTail*(1-DEHDA.Takeoff);

%% Stability limits
% neutral point limit: Third year aerospace systems slides on stability
switch AircraftData.EngineLocation(1)
    case 'Main Wing'
        tbf = 1;
    case {'Fuselage','Horizontal Stabiliser'}
        % the factor (1-de/da) must be reduced by 10% - Torenbeek page 482
        tbf = 0.9;
end
% Determine cruise stability (power-off and power-on)


StickFixedNP = Aero.XAC.Aircraft.Cruise.Clean + (Aero.CLa.Tail.Cruise ./ (Aero.CLa.WingFuselage.Cruise + (Aero.CLa.Tail.Cruise*(tbf*(1 - DEHDA.Cruise))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Cruise) .* AreaRatio * (Lh / MAC) * Aero.VhV^2);
StickFixedNPP = Aero.XAC.Aircraft.CruisePower + (Aero.CLa.Tail.CruisePower ./ (Aero.CLa.WingFuselage.CruisePower + (Aero.CLa.Tail.CruisePower*(tbf*(1 - DEHDA.Cruise))* Aero.VhVPower.Cruise^2.*AreaRatio))).*(tbf*(1 - DEHDA.Cruise) .* AreaRatio * (Lh / MAC) * Aero.VhVPower.Cruise^2);
%StickFixedNPP = Aero.XAC.Aircraft.CruisePower + ((Aero.CLa.Tail.CruisePower*(tbf*(1 - DEHDA.Cruise))* Aero.VhVPower.Cruise^2)./(Aero.CLa.Tail.CruisePower*(tbf*(1 - DEHDA.Cruise))* Aero.VhVPower.Cruise^2*(MAC / Lh) + ((MAC / Lh) * Aero.CLa.WingFuselage.CruisePower .* (1./AreaRatio))))';
%StickFixedNP = (Aero.XAC.Aircraft.Cruise.Clean + (Aero.CLa.Tail.Cruise / Aero.CLa.Aircraft.Cruise)*(tbf*(1 - DEHDA.Cruise) * AreaRatio * (Lh / MAC) * Aero.VhV^2))';
%StickFixedNPP = (Aero.XAC.Aircraft.CruisePower + (Aero.CLa.Tail.CruisePower / Aero.CLa.Aircraft.CruisePower)*(tbf*(1 - DEHDA.Cruise) * AreaRatio * (Lh / MAC) * Aero.VhVPower.Cruise^2))'; 
% Same for takeoff and landing config. Note: these include the Static Margin already!
TSFNP = - Aero.SM + Aero.XAC.Aircraft.Takeoff.Clean + (Aero.CLa.Tail.Takeoff ./ (Aero.CLa.WingFuselage.Takeoff + (Aero.CLa.Tail.Takeoff*(tbf*(1 - DEHDA.Takeoff))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Takeoff) .* AreaRatio * (Lh / MAC) * Aero.VhV^2);
TSFNPP = - Aero.SM + Aero.XAC.Aircraft.TakeoffPower + (Aero.CLa.Tail.TakeoffPower ./ (Aero.CLa.WingFuselage.TakeoffPower + (Aero.CLa.Tail.TakeoffPower*(tbf*(1 - DEHDA.Takeoff))* Aero.VhVPower.Takeoff^2.*AreaRatio))).*(tbf*(1 - DEHDA.Takeoff) .* AreaRatio * (Lh / MAC) * Aero.VhVPower.Takeoff^2);
LSFNP = - Aero.SM + Aero.XAC.Aircraft.Landing.Clean + (Aero.CLa.Tail.Landing ./ (Aero.CLa.WingFuselage.Landing + (Aero.CLa.Tail.Landing*(tbf*(1 - DEHDA.Landing))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Landing) .* AreaRatio * (Lh / MAC) * Aero.VhV^2);
LSFNPP = - Aero.SM + Aero.XAC.Aircraft.LandingPower + (Aero.CLa.Tail.LandingPower ./ (Aero.CLa.WingFuselage.LandingPower + (Aero.CLa.Tail.LandingPower*(tbf*(1 - DEHDA.Landing))* Aero.VhVPower.Landing^2.*AreaRatio))).*(tbf*(1 - DEHDA.Landing) .* AreaRatio * (Lh / MAC) * Aero.VhVPower.Landing^2);

%TSFNP = (Aero.XAC.Aircraft.Takeoff.Clean + (Aero.CLa.Tail.Takeoff / Aero.CLa.Aircraft.Takeoff)*(tbf*(1 - DEHDA.Takeoff) * AreaRatio * (Lh / MAC) * Aero.VhV^2))' - Aero.SM;  
%TSFNPP = (Aero.XAC.Aircraft.TakeoffPower + (Aero.CLa.Tail.TakeoffPower / Aero.CLa.Aircraft.TakeoffPower)*(tbf*(1 - DEHDA.Takeoff) * AreaRatio * (Lh / MAC) * Aero.VhVPower.Takeoff^2))' - Aero.SM; 
%LSFNP = (Aero.XAC.Aircraft.Landing.Clean + (Aero.CLa.Tail.Landing / Aero.CLa.Aircraft.Landing)*(tbf*(1 - DEHDA.Landing) * AreaRatio * (Lh / MAC) * Aero.VhV^2))' - Aero.SM; 
%LSFNPP = (Aero.XAC.Aircraft.LandingPower + (Aero.CLa.Tail.LandingPower / Aero.CLa.Aircraft.LandingPower)*(tbf*(1 - DEHDA.Landing) * AreaRatio * (Lh / MAC) * Aero.VhVPower.Landing^2))' - Aero.SM; 

% Adding the stability margin
StickFixedNPSM = StickFixedNP - Aero.SM;
StickFixedNPPSM = StickFixedNPP - Aero.SM;

%% Maneuvre point limit
%  Torenbeek - CURRENTLY NOT USED!
%StickFixedMP = StickFixedNPSM + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lh^2*Aero.CLa.Tail.Cruise)/(AircraftData.WeightResults.HarmonicMission.MTOM*MAC));
%StickFixedMPP = StickFixedNPPSM + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lh^2*Aero.CLa.Tail.CruisePower)/(AircraftData.WeightResults.HarmonicMission.MTOM*MAC));

%% Control limits - Torenbeek Page 324
% Control Stall
% Since the flaps are not sized in the Initiator, the approximation on page
% 324 is used to compute the ratio between pitching moment at quarter chord
% and maximum lift coefficient.
%Aero.Cm4toDfCLmax = -0.445; %For double slotted Fowler flaps
%NB Cm2toCLmax.Landing not used?
%Aero.Cm4toCLmax.Landing = Aero.CMC4.Landing/(Aero.CL.Landing);
%Aero.Cm4toCLmax.LandingPower = Aero.CMC4.LandingPower/(Aero.CL.Landing);    % Aero.Cm4toDfCLmax*(1 - (1.5*cos(WingSweepQC))/Aero.CL.Landing); 
%ControlStall = (AreaRatio*(Lh/MAC)*((Aero.VhV^2*Aero.CLh)/Aero.CL.Landing)) + 0.25 - Aero.Cm4toCLmax.Landing;
% ControlStall = Aero.XAC.Aircraft.Landing.Clean - (Aero.CMac.Aircraft.Landing/(Aero.CLmax.Landing))+...
%                (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh/MAC)*Aero.VhV^2;
ControlStall = 0.25 - (Aero.CM4C.Aircraft.Landing/(Aero.CLmax.Landing))+...
               (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh/MAC)*Aero.VhV^2;           
% ControlStallP = Aero.XAC.Aircraft.LandingPower - (Aero.CMac.Aircraft.LandingPower/(Aero.CLmax.Landing))+...
%                (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh/MAC)*Aero.VhVPower.Landing^2;
ControlStallP = 0.25 - (Aero.CM4C.Aircraft.LandingPower/(Aero.CLmax.Landing))+...
               (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh/MAC)*Aero.VhVPower.Landing^2;
%% Take-off rotation - Torenbeek pag 325
%Control authority required to take-off at a determined angular speed
%Aero.Cm4toCLmax.Takeoff = Aero.CMC4.Takeoff/(Aero.CL.Takeoff);                                                 %Aero.Cm4toDfCLmax*(1 - (1.5*cos(WingSweepQC))/Aero.CL.Takeoff); 
%Aero.Etah.Takeoff = (((tLEMAC + 0.25*tMAC-LEMAC(1))-(MainGear{1,1}.Position(1)+WingShift-LEMAC(1)))/(Lh))*Aero.VhV^2;
%Aero.Etaqh.Takeoff = 1 + (Aero.CLa.Tail.Takeoff/Aero.CLh.Takeoff)*((AircraftData.PitchRate.Takeoff*((tLEMAC + 0.25*tMAC-LEMAC(1))-(MainGear{1,1}.Position(1)+WingShift-LEMAC(1))))/(Aero.Velocity.VR.Takeoff));
% ControlTakeoffRotation = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2*(AircraftData.AreaRatio.*(Lh/MAC)*...
%                          ((Aero.Etah.Takeoff*Aero.Etaqh.Takeoff*Aero.CLh)/Aero.CL.Takeoff)-Aero.Cm4toCLmax.Takeoff-...
%                          (Aero.CL.Rotation.Takeoff/Aero.CLh)*(((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-0.25))+...
%                          ((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-((AircraftData.ZT(1)*Aero.ThrustWeight)/MAC);
% ControlTakeoffRotationOLD = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2*(((Aero.Etah.Takeoff*Aero.Etaqh.Takeoff*Aero.CLh.Takeoff)/(Aero.CL.Takeoff))*...
%                          ((AreaRatio.*(Lh/MAC))-(Aero.CL.Rotation.Takeoff/Aero.CLh.Takeoff)*...
%                          (((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-0.25))-...
%                           Aero.Cm4toCLmax.Takeoff)+...
%                           ((MainGear{1,1}.Position(1)+WingShift-LEMAC(1))/MAC)-((AircraftData.ZT(1)*Aero.ThrustWeight)/MAC);
%                       
% % JYB derivation 
% % (Based on Torenbeek's components, rewritten to x_cg = function(Sh/S)
% Xac = WingShift + LEMAC(1)+MAC*0.25; % AC of wing only, which excludes fuselage+nacelle shift of AC
% Xg = WingShift + MainGear{1,1}.Position(1);
% Xh = Lh+Xac;
% VsVr2 = (Aero.Velocity.VS.Takeoff/Aero.Velocity.VR.Takeoff)^2;
% Cm = Aero.CMC4.Takeoff; % Only the wing component, fuselage+nacelle (not thrust) are also relevant
% Clh_star = Aero.CLh.Takeoff + Aero.CLa.Tail.Takeoff * AircraftData.PitchRate.Takeoff*(Xh-Xg)/Aero.Velocity.VR.Takeoff;
% ControlTakeoffRotation = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
%                         + Clh_star*(Xh-Xg)*AreaRatio*Aero.VhV^2 ...  moment from tail lift (including upwash due to pitch rate)
%                         + Aero.CL.Takeoff*VsVr2*(Xg-Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used)
%                         - Cm*MAC) ... moment from pitching moment
%                         / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
%                         - LEMAC(1)) ...  subtract MAC location
%                         / MAC; % Normalize with MAC
% % Power
% Clh_starPower = Aero.CLh.Takeoff + Aero.CLa.Tail.TakeoffPower * AircraftData.PitchRate.Takeoff*(Xh-Xg)/Aero.Velocity.VR.Takeoff;
% ControlTakeoffRotationP = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
%                         + Clh_starPower*(Xh-Xg)*AreaRatio*Aero.VhVPower.Takeoff^2 ...  moment from tail lift (including upwash due to pitch rate)
%                         + Aero.CL.Takeoff*VsVr2*(Xg-Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used)
%                         - Cm*MAC) ... moment from pitching moment
%                         / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
%                         - LEMAC(1)) ...  subtract MAC location
%                         / MAC; % Normalize with MAC

%% Torenbeek rotation requirement
% Redone by TJE Schouten from the ground up to use:
%   -   Proper aerodynamic center and pitching moments
%   -   Proper lift gradients and thrust effect
%   -   Propeller only: power-on sizing included
% part position
xh = tLEMAC+0.25*tMAC;                                      % Station position of tail
xg = max(MainGear{1}.Position(1) + WingShift,LEMAC + CGmaxX(1)*MAC);    % Station position of main gear
xbarg = (xg-LEMAC(1))/MAC;
disp(['Main gear position is ' num2str(xg) ' for wing at ' num2str(WingApex) '. Wing was ' num2str(Wing.Position(1))]);
% Cycle for power off and power on condition
% The turboprop case considers power-off and power-on dependent
% variables, others only the default Takeoff case
% if strcmp(AircraftData.EngineType(1),'TurboProp')|| strcmp(AircraftData.EngineType(1),'DuctedFan')
%      imax = 2;
%      PropEfficiency = obj.Aircraft.PerformanceParameters.TakeOffPropEfficiency;
% else
%      imax = 1;
% end
% CTO = zeros(imax,length(AreaRatio));
% for i = 1:imax
%     switch i
%         case 1 
%             Condition = 'LandingPower'; %landing flare out
%             %landing flare out => landing trust to be added
%             eta_h = (xh-xg)/Lh * Aero.VhVPower.Landing^2;
%             if strcmp(AircraftData.EngineType(1),'TurboProp') || strcmp(AircraftData.EngineType(1),'DuctedFan')
%                 Aero.TW.TakeoffPower = 1/obj.Controller.SizingModules.WingThrustLoading.Results.WP * obj.Aircraft.PerformanceParameters.LandingPropEfficiency/Aero.Velocity.VR.Takeoff/(AircraftData.WeightResults.HarmonicMission.MLM/AircraftData.WeightResults.HarmonicMission.MTOM);
%             else
%                 Aero.TW.TakeoffPower = obj.Controller.SizingModules.WingThrustLoading.Results.TW/(AircraftData.WeightResults.HarmonicMission.MLM/AircraftData.WeightResults.HarmonicMission.MTOM);
%             end
%         case 2
            %with propeller slipstream
            Condition = 'TakeoffPower';
            eta_h = (xh-xg)/Lh * Aero.VhVPower.Takeoff^2;
            if strcmp(AircraftData.EngineType(1),'TurboProp') || strcmp(AircraftData.EngineType(1),'DuctedFan')
                Aero.TW.TakeoffPower = 1/obj.Controller.SizingModules.WingThrustLoading.Results.WP * obj.Aircraft.PerformanceParameters.TakeOffPropEfficiency/Aero.Velocity.VR.Takeoff;
            else
                Aero.TW.TakeoffPower = obj.Controller.SizingModules.WingThrustLoading.Results.TW;
            end
%     end
    eta_q = 1 + Aero.CLa.Tail.(Condition)/Aero.CLh.Takeoff * (AircraftData.PitchRate.Takeoff*(xh-xg))/Aero.Velocity.VR.Takeoff;

    % TJE Schouten derivation using factors
    % Assigned numbers to each equation component of E9-44 Torenbeek
    % Shuffled around to remain with the only term including Xcg
    % Then calculates Xcg for each AreaRatio
    FAC1    =   AreaRatio*(Lh/MAC);
    FAC2    =   Aero.CLmax.Takeoff/(eta_h*eta_q*Aero.CLh.Takeoff);
%     FAC3    =   Aero.CMac.Aircraft.TakeoffPower/Aero.CLmax.Takeoff;
    FAC3    =   Aero.CM4C.Aircraft.TakeoffPower/Aero.CLmax.Takeoff;
%     FAC3    =   Aero.CMC4Wing.(Condition)/Aero.CLmax.Takeoff;
%     FAC4    =   Aero.CL.Rotation.(Condition)/Aero.CLh.Takeoff * (xbarg - Aero.XAC.Aircraft.TakeoffPower);
    FAC4    =   Aero.CL.Rotation.(Condition)/Aero.CLh.Takeoff * (xbarg - 0.25);
    LHS     =   FAC3 - ((FAC1-FAC4)/FAC2); % Total new left-hand side of equation
    % Final control at takeoff accounting for the moment aroung landing gear
%     CTO(i,:) 
    ControlRotation = -LHS*(Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2 + xbarg - (Aero.TW.(Condition)*AircraftData.ZT(1))/MAC;
% end

% if strcmp(AircraftData.EngineType(1),'TurboProp') || strcmp(AircraftData.EngineType(1),'DuctedFan')
%     ControlRotation  = CTO(1,:);
%     ControlRotationP = CTO(2,:);
% else
%     ControlRotation  = CTO(1,:);
% end               


%% Find at which tail area ratio the CG min and max values intersect with 
% the relevant fore and aft limiting lines of the X-plot

% if ~(strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail',true)) && isempty(obj.Aircraft.findPart('VerticalTail',true))) %no duuc
%     if strcmp(AircraftData.EngineType(1),'TurboProp')

%    StickFixedNPintersect = max(0,interp1(StickFixedNP,   AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%    StickFixedNPPintersect = max(0,interp1(StickFixedNPP,  AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%    StickFixedMPintersect = max(0,interp1(StickFixedMP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%    ControlTakeoffRotationintersect = max(0,interp1(ControlTakeoffRotation,AircraftData.AreaRatio,CGminX,'linear','extrap'));
%    ControlTakeoffRotationPintersect = max(0,interp1(ControlTakeoffRotationP,AircraftData.AreaRatio,CGminX,'linear','extrap'));

    % Cruise neutral points, both in power off and power on. 
%     StickFixedNPSMintersect     = max(interp1(StickFixedNPSM, AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%     StickFixedNPPSMintersect    = max(interp1(StickFixedNPPSM,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
    % Stability at landing and takeoff config added, both power off and power on
%     StickFixedTNPSMintersect    = max(interp1(TSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%     StickFixedTNPPSMintersect   = max(interp1(TSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%     StickFixedLNPSMintersect    = max(interp1(LSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%     StickFixedLNPPSMintersect   = max(interp1(LSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
%     % Control at stall in landing configurations, power off & on
%     ControlStallintersect       = max(interp1(ControlStall,AircraftData.AreaRatio,CGminX,'linear','extrap'));
%     ControlStallPintersect      = max(interp1(ControlStallP,AircraftData.AreaRatio,CGminX,'linear','extrap'));
    % Control for rotation requirement, p[ower off & on
    % Note: power off makes sense as Vr is surpassed V_decision at which an
    %       aborted take-off is no longer valid. Ideally one only considers one
    %       engine inoperative instead of both, assymmetrical effects not included.
%     ControlRotationintersect    = max(interp1(ControlRotation,AircraftData.AreaRatio,CGminX,'linear','extrap'));
%     ControlRotationPintersect   = max(interp1(ControlRotation,AircraftData.AreaRatio,CGminX,'linear','extrap'));
    % Tail size is determined by the maximum required size for all X-plot limits
%     TailSize = max([StickFixedNPSMintersect  StickFixedNPPSMintersect  ...
%                     StickFixedTNPSMintersect StickFixedTNPPSMintersect ...
%                     StickFixedLNPSMintersect StickFixedLNPPSMintersect ...
%                     ControlStallintersect    ControlStallPintersect    ...
%                     ControlRotationPintersect]);
%     else
        StickFixedNPSMintersect     = max(interp1(StickFixedNPSM, AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        StickFixedNPPSMintersect    = max(interp1(StickFixedNPPSM,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        % Stability at landing and takeoff config added
        StickFixedTNPSMintersect    = max(interp1(TSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        StickFixedTNPPSMintersect   = max(interp1(TSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        StickFixedLNPSMintersect    = max(interp1(LSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        StickFixedLNPPSMintersect   = max(interp1(LSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
        % Control at stall in landing configurations, power off & on
        ControlStallintersect       = max(interp1(ControlStall,AircraftData.AreaRatio,CGminX,'linear','extrap'));
        ControlStallPintersect      = max(interp1(ControlStallP,AircraftData.AreaRatio,CGminX,'linear','extrap'));
        % Control for rotation requirement, p[ower off & on
        % Note: power off makes sense as Vr is surpassed V_decision at which an
        %       aborted take-off is no longer valid. Ideally one only considers one
        %       engine inoperative instead of both, assymmetrical effects not included.
        ControlRotationintersect    = max(interp1(ControlRotation,AircraftData.AreaRatio,CGminX,'linear','extrap'));
        % Tail size is determined by the maximum required size for all X-plot limits
        TailSize = max([StickFixedNPSMintersect  StickFixedNPPSMintersect  ...
                        StickFixedTNPSMintersect StickFixedTNPPSMintersect ...
                        StickFixedLNPSMintersect StickFixedLNPPSMintersect ...
                        ControlStallintersect    ControlStallPintersect    ...
                        ControlRotationintersect]);
%     end
% else
%     TailSize = AreaRatioDes;
% end
%% Output Parameters
% %Output.StickFixedNP             = StickFixedNP;
% Output.StickFixedNPPSM          = StickFixedNPPSM;
% Output.StickFixedNPSM           = StickFixedNPSM;
% % Output.StickFixedMP             = StickFixedMP;
% % Output.StickFixedMPP            = StickFixedMPP;
% Output.ControlStall             = ControlStall;
% Output.ControlStallP            = ControlStallP;
% %Output.ControlTakeoffRotation   = ControlTakeoffRotation;
% %Output.ControlTakeoffRotationP  = ControlTakeoffRotationP;
% Output.ControlRotation          = ControlRotation;
% % if strcmp(AircraftData.EngineType(1),'TurboProp')
% %     Output.ControlRotationP         = ControlRotationP;
% % end
% Output.AreaRatio                = TailSize;

%% Compliance
HTresNew.MainWingXnew           = WingApex/AircraftData.FuselageLength;
HTresNew.AreaRatio              = TailSize;
% Power-off stability
HTresNew.StickFixedNPSM         = interp1(AircraftData.AreaRatio,StickFixedNPSM,TailSize);
HTresNew.StickFixedNPPSM        = interp1(AircraftData.AreaRatio,StickFixedNPPSM,TailSize);
%HTresNew.StickFixedNP           = interp1(AircraftData.AreaRatio,StickFixedNP,TailSize);
%HTresNew.StickFixedNPP          = interp1(AircraftData.AreaRatio,StickFixedNPP,TailSize);
% Power-on stability
HTresNew.StickFixedTSFNP        = interp1(AircraftData.AreaRatio,TSFNP,TailSize);  
HTresNew.StickFixedTSFNPP       = interp1(AircraftData.AreaRatio,TSFNPP,TailSize);  
HTresNew.StickFixedLSFNP        = interp1(AircraftData.AreaRatio,LSFNP,TailSize);  
HTresNew.StickFixedLSFNPP       = interp1(AircraftData.AreaRatio,LSFNPP,TailSize);  
% ----------------------------------------------------------
% Power-off controlability
%HTresNew.ControlTakeoffRotation = interp1(AircraftData.AreaRatio,ControlTakeoffRotation,TailSize);
HTresNew.ControlRotation        = interp1(AircraftData.AreaRatio,ControlRotation,TailSize);
HTresNew.ControlStall           = interp1(AircraftData.AreaRatio,ControlStall,TailSize);
% Power-on controlability
%HTresNew.ControlTakeoffRotationP= interp1(AircraftData.AreaRatio,ControlTakeoffRotationP,TailSize);
% if strcmp(AircraftData.EngineType(1),'TurboProp')
%     HTresNew.ControlRotationP        = interp1(AircraftData.AreaRatio,ControlRotationP,TailSize);
% end
HTresNew.ControlStallP           = interp1(AircraftData.AreaRatio,ControlStallP,TailSize);

% End results
%HTresNew.StaticMargin           = HTresNew.StickFixedNP - HTresNew.StickFixedNPSM;
HTresNew.CGmin                  = CGminX(1);
HTresNew.CGmax                  = CGmaxX(1);
% Check the control limit
if HTresNew.ControlRotation > HTresNew.ControlStall
    Limit = ControlRotation;
    CLa = Aero.CLa.Tail.Takeoff;
else
    Limit = HTresNew.ControlStall;
    CLa = Aero.CLa.Tail.Landing;
end
% ----------------------------------------------------------
% Compliance 
% Power-off
%ComplianceFlags.StickFixedNP              = false;
ComplianceFlags.StickFixedNPSM            = false;
ComplianceFlags.StickFixedTSFNP           = false;
ComplianceFlags.StickFixedLSFNP           = false;
%ComplianceFlags.ControlTakeoffRotation    = false;
ComplianceFlags.ControlRotation           = false;
ComplianceFlags.ControlStall              = false;
% Power-on
%ComplianceFlags.StickFixedNPP             = false;
ComplianceFlags.StickFixedNPPSM           = false;
ComplianceFlags.StickFixedTSFNPP          = false;
ComplianceFlags.StickFixedLSFNPP          = false;
%ComplianceFlags.ControlTakeoffRotationP   = false;
% if strcmp(AircraftData.EngineType(1),'TurboProp')
%     ComplianceFlags.ControlRotationP          = false;
% else
%     ComplianceFlags.ControlRotationP          = true;
% end
ComplianceFlags.ControlStallP             = false;
% ----------------------------------------------------------
% Stability
%if HTresNew.StickFixedNP >= HTresNew.CGmax  
%    ComplianceFlags.StickFixedNP = true;
%end
if HTresNew.StickFixedNPSM >= HTresNew.CGmax
    ComplianceFlags.StickFixedNPSM = true;
end
if HTresNew.StickFixedTSFNP >= HTresNew.CGmax
    ComplianceFlags.StickFixedTSFNP = true;
end
if HTresNew.StickFixedLSFNP >= HTresNew.CGmax
    ComplianceFlags.StickFixedLSFNP = true;
end
% Stability power-on
%if HTresNew.StickFixedNPP >= HTresNew.CGmax  
%    ComplianceFlags.StickFixedNPP = true;
%end
if HTresNew.StickFixedNPPSM >= HTresNew.CGmax
    ComplianceFlags.StickFixedNPPSM = true;
end
if HTresNew.StickFixedTSFNPP >= HTresNew.CGmax
    ComplianceFlags.StickFixedTSFNPP = true;
end
if HTresNew.StickFixedLSFNPP >= HTresNew.CGmax
    ComplianceFlags.StickFixedLSFNPP = true;
end
% ----------------------------------------------------------
% Controllability
% if HTresNew.ControlTakeoffRotation <= HTresNew.CGmin
%     ComplianceFlags.ControlTakeoffRotation = true;
% end
if HTresNew.ControlRotation <= HTresNew.CGmin
    ComplianceFlags.ControlRotation = true;
end
if HTresNew.ControlStall <= HTresNew.CGmin
    ComplianceFlags.ControlStall = true;
end
% Controllability power-on
% if HTresNew.ControlTakeoffRotationP <= HTresNew.CGmin
%     ComplianceFlags.ControlTakeoffRotationP = true;
% end
% if strcmp(AircraftData.EngineType(1),'TurboProp')
%     if HTresNew.ControlRotationP <= HTresNew.CGmin
%         ComplianceFlags.ControlRotationP = true;
%     end
% end
if HTresNew.ControlStallP <= HTresNew.CGmin
    ComplianceFlags.ControlStallP = true;
end

% Set total compliance
HTresNew.ComplianceFlags = ComplianceFlags;
% To output when final loop is run
if DrawPlot
    obj.Results = HTresNew;
    obj.Results.ComplianceFlags = ComplianceFlags;
end

%% Determine New HorizontalStabilityEffectiveness
% Determine the location of the wing LEMAC 
Wing = obj.Aircraft.findPart('MainWing');
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);

% determine how much the wing has been shifted from its original location
WingShift = WingApex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;

% Tail Arm [m]
[Lh, ~] = GeometryEstimation.getTailArm(obj, WingApex);

% Determine new HTailEff
HTeffNew = TailSize * Lh/AircraftData.MAC * CLa;

%% Determine Output
% if strcmp(obj.Aircraft.Type, 'DUUC')|| strcmp(AircraftData.EngineType(1),'DuctedFan')
%     Output = HTeffNew; % HTeff should be minimized
% else
    Output = TailSize; % Tail size should be minimized
% end

%% Plots
if DrawPlot
    % Defining colors and line styles for plots
    % Colors obtained from TU Delft huisstijl
    TU_Cyaan=[0 87 170]/255;
    TU_Hemelblauw=[110 187 213]/255;
    TU_Paars=[29 028 115]/255;
    TU_Groen=[0 136 145]/255;
    TU_Warmpaars=[109 23 127]/255;
    colorvec = [TU_Cyaan; TU_Hemelblauw; TU_Paars; TU_Warmpaars; TU_Groen];
    %% X-Plot sizing method
    % Create figure
    handle = obj.Controller.getFigure(83);
    clf
    handle.Name = sprintf('Stability scissor plot');
    hold on
    % Plot stall equilibrium limits
    plot(ControlStall,AircraftData.AreaRatio,'-','Color',colorvec(1,:), 'DisplayName', 'Equilibrium landing (power-off)')
    plot(ControlStallP,AircraftData.AreaRatio,'--','Color',colorvec(1,:), 'DisplayName', 'Equilibrium landing (power-on)')
    % Plot takeoff rotation
    %plot(ControlTakeoffRotation,AircraftData.AreaRatio,'-','Color',colorvec(2,:), 'DisplayName', 'Rotation takeoff (power-off)')
    %plot(ControlTakeoffRotationP,AircraftData.AreaRatio,'--','Color',colorvec(2,:), 'DisplayName', 'Rotation takeoff (power-on)')
    plot(ControlRotation,AircraftData.AreaRatio,'-','Color','r', 'DisplayName', 'Rotation takeoff')
%     if strcmp(AircraftData.EngineType(1),'TurboProp')
%         plot(ControlRotationP,AircraftData.AreaRatio,'--','Color','r', 'DisplayName', 'Rotation takeoff (power-on)')
%     end
    % Plot neutral stability in cruise
%    %plot(StickFixedNP, AircraftData.AreaRatio,'x-','Color',[0.4 0.4 0.4], 'DisplayName', 'Neutral stability')
%    %plot(StickFixedNPP, AircraftData.AreaRatio,'x--','Color',[0.4 0.4 0.4], 'DisplayName', 'Neutral stability power-on')
    % Plot stability (including SM) for cruise
    plot(StickFixedNPSM,AircraftData.AreaRatio,'-','Color',colorvec(3,:), 'DisplayName', 'Stability cruise (power-off)')
    plot(StickFixedNPPSM, AircraftData.AreaRatio,'--','Color',colorvec(3,:), 'DisplayName', 'Stability cruise (power-on)')
    % And for takeoff
    plot(TSFNP,AircraftData.AreaRatio,'-','Color',colorvec(4,:),'DisplayName','Stability takeoff (power-off)')
    plot(TSFNPP,AircraftData.AreaRatio,'--','Color',colorvec(4,:),'DisplayName','Stability takeoff (power-on)')
    % And for landing
    plot(LSFNP,AircraftData.AreaRatio,'-','Color',colorvec(5,:),'DisplayName','Stability landing (power-off)')
    plot(LSFNPP,AircraftData.AreaRatio,'--','Color',colorvec(5,:),'DisplayName','Stability landing (power-on)')
%    %plot(StickFixedMP, AircraftData.AreaRatio,'-yx')
%    %plot(StickFixedMPP, AircraftData.AreaRatio,'--yx')
    plot([CGminX(1) CGmaxX(1)],[TailSize TailSize],'ko-', 'DisplayName','CG Excursion')
    if strcmp(obj.Aircraft.Type, 'DUUC')
        plot([-1 3], [AreaRatioDes AreaRatioDes], 'k--', 'DisplayName', 'Design S_h/S')
    end         
    % Plot data points and hide the legend entries
    %plot(HTresNew.StickFixedNP, TailSize, 'k*','HandleVisibility','off')
    %plot(HTresNew.StickFixedNPP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedNPSM, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedNPPSM, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedTSFNP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedTSFNPP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedLSFNP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedLSFNPP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.ControlStall, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.ControlStallP, TailSize, 'k*','HandleVisibility','off')
    %plot(HTresNew.ControlTakeoffRotation, TailSize, 'k*','HandleVisibility','off')
    %plot(HTresNew.ControlTakeoffRotationP, TailSize, 'k*','HandleVisibility','off')    
    plot(HTresNew.ControlRotation, TailSize, 'k*','HandleVisibility','off')
%     if strcmp(AircraftData.EngineType(1),'TurboProp')
%         plot(HTresNew.ControlRotationP, TailSize, 'k*','HandleVisibility','off')    
%     end
    % Legend and axis settings
    legend(gca,'show','Location','SouthEastOutside')
    xlabel('x_{CG} from LEMAC [x/MAC]'); xlim([-1 1]);
    ylabel('S_h/S [-]'); ylim([0 max(0.5, ceil(TailSize*10)/10)]);
    grid on

    %% Plot HorizontalStabilityEstimation for the New Wing Position
    handle = obj.Controller.getFigure(92);
    clf
    handle.Name = sprintf(['Horizontal Stability Plot for New Wing Position = ', num2str(HTresNew.MainWingXnew)]);
    hold on
    % MAC line
    plot([ 0 1], [0 0], 'k--', 'DisplayName', 'Mean Aerodynamic Chord');
    % CG Locations
    plot(HTresNew.CGmin,0,'bo', 'MarkerSize', 15,'MarkerFaceColor','none', 'DisplayName', 'X_{CG} Forward');   
    plot(HTresNew.CGmax,0,'ro', 'MarkerSize', 15,'MarkerFaceColor','none', 'DisplayName', 'X_{CG} Aft');   
    % Neutral Point Locations
    plot(HTresNew.ControlStall,0,'b^', 'MarkerSize', 10, 'DisplayName', 'Control at stall')
    plot(HTresNew.ControlStallP,0,'b^', 'MarkerSize', 10,'MarkerFaceColor','b', 'DisplayName', 'Control at stall (power-on)')
    %plot(HTresNew.ControlTakeoffRotation,0,'g^', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff')
    %plot(HTresNew.ControlTakeoffRotationP,0,'g^', 'MarkerSize', 10,'MarkerFaceColor','g', 'DisplayName', 'Control at takeoff (power-on)')
    plot(HTresNew.ControlRotation,0,'g^', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff')
%     if strcmp(AircraftData.EngineType(1),'TurboProp')
%         plot(HTresNew.ControlRotationP,0,'g^', 'MarkerSize', 10,'MarkerFaceColor','g', 'DisplayName', 'Control at takeoff (power-on)')
%     end
    plot(HTresNew.StickFixedNPSM,0,'r^', 'MarkerSize', 10, 'DisplayName', strcat(['Neutral stability S.M. = ', num2str(Aero.SM)]));
    plot(HTresNew.StickFixedNPPSM,0,'r^', 'MarkerSize', 10,'MarkerFaceColor','r', 'DisplayName', strcat(['Neutral stability S.M. = ', num2str(Aero.SM),' (power-on)']));
    %plot(HTresNew.StickFixedNP, 0,'c.', 'MarkerSize', 20, 'DisplayName', 'Neutral stability')
    legend(gca,'show','Location','EastOutside');
    xlabel('x from LEMAC [x/MAC]');
    set(gca,'ytick',[])
    xlim([-0.2 1.2]);
    title(strcat(['MainWingXPosition = ', num2str(HTresNew.MainWingXnew)]));

    %% Trim Diagram Entries
    % Landing
    CM.Landing.CGmin    = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * ( CGminX(1) - Aero.XAC.Aircraft.Landing.Clean );
    CM.Landing.CGmax    = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * ( CGmaxX(1) - Aero.XAC.Aircraft.Landing.Clean );
    CLh.Landing.CGmin   = CM.Landing.CGmin/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Landing.CGmax   = CM.Landing.CGmax/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Landing.Limit   = [-Aero.CLh.Landing Aero.CLh.Landing];   
    %-% POWER-ON LANDING
    CM.PowerOn.Landing.CGmin    = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * ( CGminX(1) - Aero.XAC.Aircraft.LandingPower);
    CM.PowerOn.Landing.CGmax    = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * ( CGmaxX(1) - Aero.XAC.Aircraft.LandingPower);
    CLh.PowerOn.Landing.CGmin   = CM.PowerOn.Landing.CGmin/(Aero.VhVPower.Landing^2 * TailSize * Lh/MAC);
    CLh.PowerOn.Landing.CGmax   = CM.PowerOn.Landing.CGmax/(Aero.VhVPower.Landing^2 * TailSize * Lh/MAC);
    CLh.PowerOn.Landing.Limit   = [-Aero.CLh.Landing Aero.CLh.Landing]; 
    %-%
    
%      CM.PowerOn.Takeoff.CGmin    = Aero.CMac.Aircraft.Takeoff...% Moment component around the aerodynamic center
%                          - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGminX(1)-xbarg)... % Moment component of the aircraft mass
%                          - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                          + Aero.TW.TakeoffPower*AircraftData.ZT(1); %moment thrust offset 
%      CM.PowerOn.Takeoff.CGmax    = Aero.CMac.Aircraft.Takeoff...% Moment component around the aerodynamic center
%                          - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGmaxX(1)-xbarg)... % Moment component of the aircraft mass
%                          - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                          + Aero.TW.TakeoffPower*AircraftData.ZT(1); %moment thrust offset 
        
     CM.PowerOn.Takeoff.CGmin    = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * ( CGminX(1) - Aero.XAC.Aircraft.TakeoffPower);
     CM.PowerOn.Takeoff.CGmax    = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * ( CGmaxX(1) - Aero.XAC.Aircraft.TakeoffPower);                     
                     
    % Required tail lift
%      CLh.Takeoff.CGmin   = CM.Takeoff.CGmin/((xh-xg)/MAC*TailSize*Aero.VhV^2);
%      CLh.Takeoff.CGmax   = CM.Takeoff.CGmax/((xh-xg)/MAC*TailSize*Aero.VhV^2);
%      CLh.Takeoff.Limit   = [-Aero.CLh.Takeoff Aero.CLh.Takeoff];     
     
%     % Power on takeoff
%     if strcmp(AircraftData.EngineType(1),'TurboProp')|| strcmp(AircraftData.EngineType(1),'DuctedFan')
%         CM.PowerOn.Takeoff.CGmin    = Aero.CMac.Aircraft.TakeoffPower...% Moment component around the aerodynamic center
%                                  - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGminX(1)-xbarg)... % Moment component of the aircraft mass
%                                  - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                                  + Aero.TW.TakeoffPower*AircraftData.ZT(1); %moment thrust offset 
%         CM.PowerOn.Takeoff.CGmax    = Aero.CMac.Aircraft.TakeoffPower...% Moment component around the aerodynamic center
%                                  - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGmaxX(1)-xbarg)... % Moment component of the aircraft mass
%                                  - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                                  + Aero.TW.TakeoffPower*AircraftData.ZT(1); %moment thrust offset 
%     else
%         CM.PowerOn.Takeoff.CGmin    = Aero.CMac.Aircraft.TakeoffPower...% Moment component around the aerodynamic center
%                                  - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGminX(1)-xbarg)... % Moment component of the aircraft mass
%                                  - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                                  ; %moment thrust offset 
%         CM.PowerOn.Takeoff.CGmax    = Aero.CMac.Aircraft.TakeoffPower...% Moment component around the aerodynamic center
%                                  - (-Aero.CLmax.Takeoff)*(Aero.Velocity.VS.Takeoff / Aero.Velocity.VR.Takeoff)^2*(CGmaxX(1)-xbarg)... % Moment component of the aircraft mass
%                                  - Aero.CLmax.Takeoff*(Aero.XAC.Aircraft.TakeoffPower-xbarg)... % Momoment component of the wing
%                                  ; %moment thrust offset 
%     end
    % Required tail lift
     CLh.PowerOn.Takeoff.CGmin   = CM.PowerOn.Takeoff.CGmin/((xh-xg)/MAC*TailSize*Aero.VhVPower.Takeoff^2);
     CLh.PowerOn.Takeoff.CGmax   = CM.PowerOn.Takeoff.CGmax/((xh-xg)/MAC*TailSize*Aero.VhVPower.Takeoff^2);

     CLh.PowerOn.Takeoff.CGmin   = CM.PowerOn.Takeoff.CGmin/(Aero.VhVPower.Takeoff^2 * TailSize * Lh/MAC);
    CLh.PowerOn.Takeoff.CGmax   = CM.PowerOn.Takeoff.CGmax/(Aero.VhVPower.Takeoff^2 * TailSize * Lh/MAC);
     
     CLh.PowerOn.Takeoff.Limit   = [-Aero.CLh.Takeoff Aero.CLh.Takeoff];     

    
%     % Cruise
%     CM.Cruise.CGmin     = Aero.CMac.Aircraft.Cruise + Aero.CLmax.Clean * ( CGminX(1) - Aero.XAC.Aircraft.Cruise.Clean );
%     CM.Cruise.CGmax     = Aero.CMac.Aircraft.Cruise + Aero.CLmax.Clean * ( CGmaxX(1) - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.CGmin     = Aero.CMac.Aircraft.Cruise + Aero.CL.Cruise * ( CGminX(1) - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.CGmax     = Aero.CMac.Aircraft.Cruise + Aero.CL.Cruise * ( CGmaxX(1) - Aero.XAC.Aircraft.Cruise.Clean );
    CLh.Cruise.CGmin    = CM.Cruise.CGmin/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Cruise.CGmax    = CM.Cruise.CGmax/(Aero.VhV^2 * TailSize * Lh/MAC);
    CLh.Cruise.Limit    = [-Aero.CLh.Cruise Aero.CLh.Cruise];    
    %-% Power-on cruise
%     CM.PowerOn.Cruise.CGmin     = Aero.CMac.Aircraft.CruisePower + Aero.CLmax.Clean * ( CGminX(1) - Aero.XAC.Aircraft.CruisePower);
%     CM.PowerOn.Cruise.CGmax     = Aero.CMac.Aircraft.CruisePower + Aero.CLmax.Clean * ( CGmaxX(1) - Aero.XAC.Aircraft.CruisePower);
    CM.PowerOn.Cruise.CGmin     = Aero.CMac.Aircraft.CruisePower + Aero.CL.Cruise * ( CGminX(1) - Aero.XAC.Aircraft.CruisePower);
    CM.PowerOn.Cruise.CGmax     = Aero.CMac.Aircraft.CruisePower + Aero.CL.Cruise * ( CGmaxX(1) - Aero.XAC.Aircraft.CruisePower);
    CLh.PowerOn.Cruise.CGmin    = CM.PowerOn.Cruise.CGmin/(Aero.VhVPower.Cruise^2 * TailSize * Lh/MAC);
    CLh.PowerOn.Cruise.CGmax    = CM.PowerOn.Cruise.CGmax/(Aero.VhVPower.Cruise^2 * TailSize * Lh/MAC);
    CLh.PowerOn.Cruise.Limit    = [-Aero.CLh.Cruise Aero.CLh.Cruise];  
    
    % Tail Limits
    CLh.PowerOff.min = min([CLh.Landing.Limit CLh.Cruise.Limit]);
    CLh.PowerOn.min  = min([CLh.PowerOn.Landing.Limit CLh.PowerOn.Takeoff.Limit CLh.PowerOn.Cruise.Limit]);
    CLh.PowerOff.max = max([CLh.Landing.Limit CLh.Cruise.Limit]);
    CLh.PowerOn.max  = max([CLh.PowerOn.Landing.Limit CLh.PowerOn.Takeoff.Limit CLh.PowerOn.Cruise.Limit]);
   
    CLh.min = min(CLh.PowerOff.min, CLh.PowerOn.min);
    CLh.max = max(CLh.PowerOff.max, CLh.PowerOn.max);
    if CLh.min == CLh.PowerOff.min && CLh.max == CLh.PowerOff.max
        obj.showMessage('Tail sizing defined by power-off scenario')
    elseif CLh.min == CLh.PowerOn.min && CLh.max == CLh.PowerOn.max
        obj.showMessage('Tail sizing defined by power-on scenario')     
    else 
        obj.showMessage('Tail sizing defined by combination of power-off and power-on scenario')     
    end
    
    %% Trim Diagram Plot
    handle = obj.Controller.getFigure(93);
    clf   
    handle.Name = sprintf('Trim Diagram');
    hold on
    % Axis definition
    ax1 = gca; % current axes
    ax1.XColor = 'k';
    ax1.YColor = 'k';
    ax1_pos = ax1.Position; % position of first axes
    % Landing Moments
    plot([Aero.CMcg.Aircraft.Landing CM.Landing.CGmin], [0 Aero.CLmax.Landing], 'g^-', 'DisplayName', 'Landing stall (full flaps, fwd cg)');
    plot([Aero.CMcg.Aircraft.Landing CM.Landing.CGmax], [0 Aero.CLmax.Landing], 'gs-', 'DisplayName', 'Landing stall (full flaps, aft cg)');
    plot([CM.Landing.CGmin CM.Landing.CGmax], [Aero.CLmax.Landing Aero.CLmax.Landing], 'g--', 'DisplayName' , 'Landing flap setting');
    % Landing power-on moments
    plot([Aero.CMcg.Aircraft.LandingPower CM.PowerOn.Landing.CGmin], [0 Aero.CLmax.Landing], 'g-.', 'DisplayName', 'Landing stall (power on, full flaps)');
    plot([Aero.CMcg.Aircraft.LandingPower CM.PowerOn.Landing.CGmax], [0 Aero.CLmax.Landing], 'g-.','HandleVisibility','off');
    plot([CM.PowerOn.Landing.CGmin CM.PowerOn.Landing.CGmax], [Aero.CLmax.Landing Aero.CLmax.Landing], 'g:', 'HandleVisibility','off');
%     % Takeoff Moments
%     plot([Aero.CMac.Aircraft.Takeoff CM.Takeoff.CGmin], [0 Aero.CLmax.Takeoff], 'b^-', 'DisplayName', 'Takeoff (takeoff flaps, fwd cg)');
%     plot([Aero.CMac.Aircraft.Takeoff CM.Takeoff.CGmax], [0 Aero.CLmax.Takeoff], 'bs-', 'DisplayName', 'Takeoff (takeoff flaps, aft cg)');
%     plot([CM.Takeoff.CGmin CM.Takeoff.CGmax], [Aero.CLmax.Takeoff Aero.CLmax.Takeoff], 'b--', 'DisplayName', 'Takeoff flap setting');  
    % Takeoff power-on moments
    plot([Aero.CMcg.Aircraft.TakeoffPower CM.PowerOn.Takeoff.CGmin], [0 Aero.CLmax.Takeoff], 'b-.', 'DisplayName', 'Takeoff (power on, takeoff flaps)');
    plot([Aero.CMcg.Aircraft.TakeoffPower CM.PowerOn.Takeoff.CGmax], [0 Aero.CLmax.Takeoff], 'b-.', 'HandleVisibility','off');
    plot([CM.PowerOn.Takeoff.CGmin CM.PowerOn.Takeoff.CGmax], [Aero.CLmax.Takeoff Aero.CLmax.Takeoff], 'b:', 'HandleVisibility','off');
%     % Cruise Moments
%     plot([Aero.CMcg.Aircraft.Cruise  CM.Cruise.CGmin], [0 Aero.CLmax.Clean], 'r^-', 'DisplayName', 'Cruise (clean wing, fwd cg)');
%     plot([Aero.CMcg.Aircraft.Cruise CM.Cruise.CGmax], [0 Aero.CLmax.Clean], 'rs-', 'DisplayName', 'Cruise (clean wing, aft cg)');
%     plot([CM.Cruise.CGmin CM.Cruise.CGmax], [Aero.CLmax.Clean Aero.CLmax.Clean], 'r--', 'DisplayName' , 'Clean wing');
%     % Cruise power-on moments
%     plot([Aero.CMcg.Aircraft.CruisePower CM.PowerOn.Cruise.CGmin], [0 Aero.CLmax.Clean], 'r-.', 'DisplayName', 'Cruise (power on, clean wing)');
%     plot([Aero.CMcg.Aircraft.CruisePower CM.PowerOn.Cruise.CGmax], [0 Aero.CLmax.Clean], 'r-.', 'HandleVisibility','off');
%     plot([CM.PowerOn.Cruise.CGmin CM.PowerOn.Cruise.CGmax], [Aero.CLmax.Clean Aero.CLmax.Clean], 'r:', 'HandleVisibility','off');
    % Cruise Moments
    plot([Aero.CMcg.Aircraft.Cruise  CM.Cruise.CGmin], [0 Aero.CL.Cruise], 'r^-', 'DisplayName', 'Cruise (clean wing, fwd cg)');
    plot([Aero.CMcg.Aircraft.Cruise CM.Cruise.CGmax], [0 Aero.CL.Cruise], 'rs-', 'DisplayName', 'Cruise (clean wing, aft cg)');
    plot([CM.Cruise.CGmin CM.Cruise.CGmax], [Aero.CL.Cruise Aero.CL.Cruise], 'r--', 'DisplayName' , 'Clean wing');
    % Cruise power-on moments
    plot([Aero.CMcg.Aircraft.CruisePower CM.PowerOn.Cruise.CGmin], [0 Aero.CL.Cruise], 'r-.', 'DisplayName', 'Cruise (power on, clean wing)');
    plot([Aero.CMcg.Aircraft.CruisePower CM.PowerOn.Cruise.CGmax], [0 Aero.CL.Cruise], 'r-.', 'HandleVisibility','off');
    plot([CM.PowerOn.Cruise.CGmin CM.PowerOn.Cruise.CGmax], [Aero.CL.Cruise Aero.CL.Cruise], 'r:', 'HandleVisibility','off');


    % Axis 1 label
    xlabel('C_{m_{Tail-Off}} [-]');
    ylabel('C_{L_{Tail-Off}} [-]') 
    grid on
    % Axis 2 label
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
%     if strcmp(obj.Aircraft.Type, 'DUUC')|| strcmp(AircraftData.EngineType(1),'DuctedFan')
%         line(-[Aero.CLh.Idle Aero.CLh.Idle], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1,'Color', 'k', 'DisplayName', 'Tail Lift Min Limit (Power-Off)') 
%         line([Aero.CLh.Idle Aero.CLh.Idle], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'k', 'DisplayName', 'Tail Lift Max Limit (Power-Off)') 
%         line(-[Aero.CLh.Takeoff Aero.CLh.Takeoff], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1,'Color', 'm', 'DisplayName', 'Tail Lift Min Limit (Max Power)') 
%         line([Aero.CLh.Takeoff Aero.CLh.Takeoff], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'm', 'DisplayName', 'Tail Lift Max Limit (Max Power)') 
%     else      
%         line([CLh.min CLh.min], [0 ax1.YLim(2)], 'LineStyle', ':', 'LineWidth', 1,'Color', 'k', 'DisplayName', 'Tail Lift Min Limit') 
%         line([CLh.max CLh.max], [0 ax1.YLim(2)], 'LineStyle', '-.', 'LineWidth', 1,'Color', 'k', 'DisplayName', 'Tail Lift Max Limit') 
%     end
    xlabel('C_{L_{H}} [-]')
    vec_pos = get(get(gca, 'XLabel'), 'Position');
    set(get(gca, 'XLabel'), 'Position', vec_pos + [0 -0.15 0]);
    legend(ax1,'show','Location','SouthEast');
    legend(ax2,'show','Location','NorthEast');
    hold off
    
end
end
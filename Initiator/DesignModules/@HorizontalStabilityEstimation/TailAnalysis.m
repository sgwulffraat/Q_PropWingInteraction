function [TailSize,WingApexNew] = TailAnalysis(obj,FwdWingApex,AftWingApex,Aero,AircraftData,DEHDA,DrawPlot)
%% Determine the aerodynamic parameters required based upon current wing position
Wing = obj.Aircraft.findPart('MainWing');
WingApex = Wing.Position(1);

Aero = StabilityAero(obj,WingApex,Aero,AircraftData);
% Required parts
Wing = obj.Aircraft.findPart('MainWing');
MainGear = obj.Aircraft.findPart('landinggear');
Fuselage = obj.Aircraft.findPart('Fuselage');

% Determine the location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMAC = MACpos(1);

% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
% CG min and max values at current wing position based on fits made 
% during CG analysis with shifted wing giving current CG shift
WingPositions = linspace(FwdWingApex,AftWingApex,AircraftData.DataPoints);

CGminX = polyval(AircraftData.CGfit{1},WingPositions*Fuselage.Length);
CGmaxX = polyval(AircraftData.CGfit{2},WingPositions*Fuselage.Length);

%disp(['CG Limits are ' num2str(CGminX(1)) ' and ' num2str(CGmaxX(1))]);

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
    Lh.cruise = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Cruise.Clean);      
    Lh.landing = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Landing.Clean);      
    Lh.takeoff = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Takeoff.Clean);      
    
    Lh.poweron.cruise = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.CruisePower);      
    Lh.poweron.landing = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.LandingPower);      
    Lh.poweron.takeoff = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.TakeoffPower);       
    
elseif strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    
    % DUUC Tail arm
    tMAC = obj.Aircraft.Parts.Engine1.Nacelle.Section.Chord;
    tLEMAC = obj.Aircraft.Parts.Engine1.Nacelle.Position(1);
    [Lh, ~] = GeometryEstimation.getTailArm(obj, WingApex);
end  

%% Area Ratio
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
% 

%MH: switched off
% switch AircraftData.EngineType(1)
%     case 'TurboProp'
%         DEHDAin = DEHDA;
%         clear DEHDA
%         DEHDA.Cruise    = Aero.Prop.Slip.DEHDA.Cruise;
%         DEHDA.Landing   = Aero.Prop.Slip.DEHDA.Landing;
%         DEHDA.Takeoff   = Aero.Prop.Slip.DEHDA.Takeoff;
%     otherwise
        DEHDAin = DEHDA;
        clear DEHDA
        DEHDA.Cruise    = DEHDAin;
        DEHDA.Landing   = DEHDAin;
        DEHDA.Takeoff   = DEHDAin;
% end
% 
%% Total aircraft lift gradients
if strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))
    fTail = AircraftData.AreaRatioDes;
else
    fTail = Tail.Area/Wing.Area;
end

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


StickFixedNP = Aero.XAC.Aircraft.Cruise.Clean + (Aero.CLa.Tail.Cruise ./ (Aero.CLa.WingFuselage.Cruise + (Aero.CLa.Tail.Cruise*(tbf*(1 - DEHDA.Cruise))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Cruise) .* AreaRatio * (Lh.cruise / MAC) * Aero.VhV^2);
StickFixedNPP = Aero.XAC.Aircraft.CruisePower + (Aero.CLa.Tail.CruisePower ./ (Aero.CLa.WingFuselage.CruisePower + (Aero.CLa.Tail.CruisePower*(tbf*(1 - DEHDA.Cruise))* Aero.VhVPower.Cruise^2.*AreaRatio))).*(tbf*(1 - DEHDA.Cruise) .* AreaRatio * (Lh.poweron.cruise / MAC) * Aero.VhVPower.Cruise^2);

% Same for takeoff and landing config. Note: these include the Static Margin already!
TSFNP = - Aero.SM + Aero.XAC.Aircraft.Takeoff.Clean + (Aero.CLa.Tail.Takeoff ./ (Aero.CLa.WingFuselage.Takeoff + (Aero.CLa.Tail.Takeoff*(tbf*(1 - DEHDA.Takeoff))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Takeoff) .* AreaRatio * (Lh.takeoff / MAC) * Aero.VhV^2);
TSFNPP = - Aero.SM + Aero.XAC.Aircraft.TakeoffPower + (Aero.CLa.Tail.TakeoffPower ./ (Aero.CLa.WingFuselage.TakeoffPower + (Aero.CLa.Tail.TakeoffPower*(tbf*(1 - DEHDA.Takeoff))* Aero.VhVPower.Takeoff^2.*AreaRatio))).*(tbf*(1 - DEHDA.Takeoff) .* AreaRatio * (Lh.poweron.takeoff / MAC) * Aero.VhVPower.Takeoff^2);
LSFNP = - Aero.SM + Aero.XAC.Aircraft.Landing.Clean + (Aero.CLa.Tail.Landing ./ (Aero.CLa.WingFuselage.Landing + (Aero.CLa.Tail.Landing*(tbf*(1 - DEHDA.Landing))* Aero.VhV^2.*AreaRatio))).*(tbf*(1 - DEHDA.Landing) .* AreaRatio * (Lh.landing / MAC) * Aero.VhV^2);
LSFNPP = - Aero.SM + Aero.XAC.Aircraft.LandingPower + (Aero.CLa.Tail.LandingPower ./ (Aero.CLa.WingFuselage.LandingPower + (Aero.CLa.Tail.LandingPower*(tbf*(1 - DEHDA.Landing))* Aero.VhVPower.Landing^2.*AreaRatio))).*(tbf*(1 - DEHDA.Landing) .* AreaRatio * (Lh.poweron.landing / MAC) * Aero.VhVPower.Landing^2);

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

% ControlStall = 0.25 - (Aero.CM4C.Aircraft.Landing/(Aero.CLmax.Landing))+...
%                (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh.landing/MAC)*Aero.VhV^2;
%                (equates to the same as below)
ControlStall = Aero.XAC.Aircraft.Landing.Clean - (Aero.CMac.Aircraft.Landing/(Aero.CLmax.Landing))+...
               (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh.landing/MAC)*Aero.VhV^2;           
% ControlStallP = 0.25 - (Aero.CM4C.Aircraft.LandingPower/(Aero.CLmax.Landing))+...
%                (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh/MAC)*Aero.VhVPower.Landing^2;
ControlStallP = Aero.XAC.Aircraft.LandingPower - (Aero.CMac.Aircraft.LandingPower/(Aero.CLmax.Landing))+...
               (Aero.CLh.Landing/(Aero.CLmax.Landing))*AreaRatio*(Lh.poweron.landing/MAC)*Aero.VhVPower.Landing^2;
%% Take-off rotation - Torenbeek pag 325
%Control authority required to take-off at a determined angular speed
% Redone by TJE Schouten from the ground up to use:
%   -   Proper aerodynamic center and pitching moments
%   -   Proper lift gradients and thrust effect
%   -   Propeller only: power-on sizing included
% part position
    xh = tLEMAC+0.25*tMAC;                                      % Station position of tail
%     xg = max(MainGear{1}.Position(1),LEMAC + CGmaxX(1)*MAC);    % Station position of main gear
    xg = MainGear{1}.Position(1);
    xbarg = (xg-LEMAC(1))/MAC;
%     disp(['Main gear position is ' num2str(xg) ' for wing at ' num2str(WingApex) '. Wing was ' num2str(Wing.Position(1))]);
    Condition = 'TakeoffPower';
    eta_h = (xh-xg)/Lh.poweron.takeoff * Aero.VhVPower.Takeoff^2;
    if strcmp(AircraftData.EngineType(1),'TurboProp') || strcmp(AircraftData.EngineType(1),'DuctedFan')
        Aero.TW.TakeoffPower = 1/Aero.PowerWeight * obj.Aircraft.PerformanceParameters.TakeOffPropEfficiency/Aero.Velocity.VR.Takeoff;
    else
        Aero.TW.TakeoffPower = Aero.ThrustWeight;
    end
    %     end
    eta_q = 1 + Aero.CLa.Tail.(Condition)/Aero.CLh.Takeoff * (AircraftData.PitchRate.Takeoff*(xh-xg))/Aero.Velocity.VR.Takeoff;

    % TJE Schouten derivation using factors
    % Assigned numbers to each equation component of E9-44 Torenbeek
    % Shuffled around to remain with the only term including Xcg
    % Then calculates Xcg for each AreaRatio
    FAC1    =   AreaRatio*(Lh.poweron.takeoff/MAC);
    FAC2    =   Aero.CLmax.Takeoff/(eta_h*eta_q*Aero.CLh.Takeoff);
     FAC3    =   Aero.CMac.Aircraft.TakeoffPower/Aero.CLmax.Takeoff;
%    FAC3    =   Aero.CM4C.Aircraft.TakeoffPower/Aero.CLmax.Takeoff;
%     FAC3    =   Aero.CMC4Wing.(Condition)/Aero.CLmax.Takeoff;
     FAC4    =   Aero.CL.Rotation.(Condition)/Aero.CLh.Takeoff * (xbarg - Aero.XAC.Aircraft.TakeoffPower);
%    FAC4    =   Aero.CL.Rotation.(Condition)/Aero.CLh.Takeoff * (xbarg - 0.25);
    LHS     =   FAC3 - ((FAC1-FAC4)/FAC2); % Total new left-hand side of equation
    % Final control at takeoff accounting for the moment aroung landing gear
    ControlRotation = -LHS/(Aero.Velocity.VS.Takeoff/Aero.Velocity.VR.Takeoff)^2 + xbarg - (Aero.TW.(Condition)*AircraftData.ZT(1))/MAC;
             


%% Find at which tail area ratio the CG min and max values intersect with 
% the relevant fore and aft limiting lines of the X-plot and what is the
% associated wing position

%find max xcg/mac value for control lines
[lowerlimit] = max(ControlStall,ControlStallP);

%find min xcg/mac value for stability lines
[upperlimit] = min(min(min(min(min(StickFixedNPSM,StickFixedNPPSM),TSFNP),TSFNPP),LSFNP),LSFNPP);

% [diff] = upperlimit-lowerlimit;
    
[cgdiff] = CGmaxX - CGminX;
   
handle = obj.Controller.getFigure(84);
clf
handle.Name = sprintf('Stability scissor plot matching');
hold on
plot(CGmaxX,WingPositions,'ob');

plot(CGminX,WingPositions,'or');
plot(upperlimit,AreaRatio,'xg');
plot(lowerlimit,AreaRatio,'xk');
    xlabel('x_{CG} from LEMAC [x/MAC]'); xlim([-1 1]);
    ylabel('S_h/S [-]'); ylim([0 1]);
hold off
%find difference, interpolate with cg for wingshift bound to find where
%they would match
areaRatioNew = NaN*ones(size(CGminX));
upperLimitMatch = NaN*ones(size(CGminX));
actualDiff = NaN*ones(size(CGminX));
sanitycheck = NaN*ones(size(CGminX));

for ind = 1:length(CGminX)
    currentCGminX = CGminX(ind);
    areaRatioNew(ind) = interp1(lowerlimit,AreaRatio,currentCGminX,'linear',NaN);
    if ~isnan(areaRatioNew(ind))
        upperLimitMatch(ind) = interp1(AreaRatio,upperlimit,areaRatioNew(ind),'linear',NaN);
        actualDiff(ind) = upperLimitMatch(ind) - currentCGminX;
        sanitycheck(ind) = cgdiff(ind)-actualDiff(ind);
    end
end

[value,index] = min(abs(sanitycheck));
newAreaRatio = areaRatioNew(index);
newWingPosition = WingPositions(index);

disp(['CG Limits are ' num2str(CGminX(index)) ' and ' num2str(CGmaxX(index))]);
disp(['New wing position at ' num2str(newWingPosition) '; new tail area ratio is ' num2str(newAreaRatio)]);
disp(['Change in area ratio is ' num2str(100*(newAreaRatio-(Tail.Area/Wing.Area))/(Tail.Area/Wing.Area)) '%; old ratio was ' num2str((Tail.Area/Wing.Area))]);
disp(['Wing position was ' num2str(Wing.Position(1)/Fuselage.Length) '; new position is ' num2str(newWingPosition)]);
disp(['Sanity check for scissor plot ' num2str(value)]);

TailSize = newAreaRatio;
WingApexNew = newWingPosition*Fuselage.Length;
% [Lhnew, ~] = GeometryEstimation.getTailArm(obj, WingApexNew);

 % Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
    Lhnew.cruise = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Cruise.Clean + (WingApexNew-WingApex));      
    Lhnew.landing = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Landing.Clean + (WingApexNew-WingApex));      
    Lhnew.takeoff = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.Takeoff.Clean + (WingApexNew-WingApex));   
    Lhnew.poweron.cruise = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.CruisePower + (WingApexNew-WingApex));      
    Lhnew.poweron.landing = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.LandingPower + (WingApexNew-WingApex));      
    Lhnew.poweron.takeoff = (tLEMAC + 0.25*tMAC) - (LEMAC + Aero.XAC.Aircraft.TakeoffPower + (WingApexNew-WingApex));          

%%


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
% % %         StickFixedNPSMintersect     = max(interp1(StickFixedNPSM, AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         StickFixedNPPSMintersect    = max(interp1(StickFixedNPPSM,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         % Stability at landing and takeoff config added
% % %         StickFixedTNPSMintersect    = max(interp1(TSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         StickFixedTNPPSMintersect   = max(interp1(TSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         StickFixedLNPSMintersect    = max(interp1(LSFNP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         StickFixedLNPPSMintersect   = max(interp1(LSFNPP,AircraftData.AreaRatio,CGmaxX,'linear','extrap'));
% % %         % Control at stall in landing configurations, power off & on
% % %         ControlStallintersect       = max(interp1(ControlStall,AircraftData.AreaRatio,CGminX,'linear','extrap'));
% % %         ControlStallPintersect      = max(interp1(ControlStallP,AircraftData.AreaRatio,CGminX,'linear','extrap'));
% % %         % Control for rotation requirement, p[ower off & on
% % %         % Note: power off makes sense as Vr is surpassed V_decision at which an
% % %         %       aborted take-off is no longer valid. Ideally one only considers one
% % %         %       engine inoperative instead of both, assymmetrical effects not included.
% % %         ControlRotationintersect    = max(interp1(ControlRotation,AircraftData.AreaRatio,CGminX,'linear','extrap'));
% % %         % Tail size is determined by the maximum required size for all X-plot limits
% % %         TailSize = max([StickFixedNPSMintersect  StickFixedNPPSMintersect  ...
% % %                         StickFixedTNPSMintersect StickFixedTNPPSMintersect ...
% % %                         StickFixedLNPSMintersect StickFixedLNPPSMintersect ...
% % %                         ControlStallintersect    ControlStallPintersect    ...
% % %                         ControlRotationintersect]);


%% Compliance
HTresNew.MainWingXnew           = WingApexNew/AircraftData.FuselageLength;
HTresNew.AreaRatio              = TailSize;
% Power-off stability
HTresNew.StickFixedNPSM         = interp1(AircraftData.AreaRatio,StickFixedNPSM,TailSize);
HTresNew.StickFixedNPPSM        = interp1(AircraftData.AreaRatio,StickFixedNPPSM,TailSize);

% Power-on stability
HTresNew.StickFixedTSFNP        = interp1(AircraftData.AreaRatio,TSFNP,TailSize);  
HTresNew.StickFixedTSFNPP       = interp1(AircraftData.AreaRatio,TSFNPP,TailSize);  
HTresNew.StickFixedLSFNP        = interp1(AircraftData.AreaRatio,LSFNP,TailSize);  
HTresNew.StickFixedLSFNPP       = interp1(AircraftData.AreaRatio,LSFNPP,TailSize);  
% ----------------------------------------------------------
% Power-off controlability
HTresNew.ControlRotation        = interp1(AircraftData.AreaRatio,ControlRotation,TailSize);
HTresNew.ControlStall           = interp1(AircraftData.AreaRatio,ControlStall,TailSize);
HTresNew.ControlStallP           = interp1(AircraftData.AreaRatio,ControlStallP,TailSize);

% End results
HTresNew.CGmin                  = CGminX(index);
HTresNew.CGmax                  = CGmaxX(index);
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
ComplianceFlags.StickFixedNPSM            = false;
ComplianceFlags.StickFixedTSFNP           = false;
ComplianceFlags.StickFixedLSFNP           = false;
ComplianceFlags.ControlRotation           = false;
ComplianceFlags.ControlStall              = false;
% Power-on
ComplianceFlags.StickFixedNPPSM           = false;
ComplianceFlags.StickFixedTSFNPP          = false;
ComplianceFlags.StickFixedLSFNPP          = false;
ComplianceFlags.ControlStallP             = false;
% ----------------------------------------------------------
% Stability

if HTresNew.StickFixedNPSM >= HTresNew.CGmax
    ComplianceFlags.StickFixedNPSM = true;
end
if HTresNew.StickFixedTSFNP >= HTresNew.CGmax
    ComplianceFlags.StickFixedTSFNP = true;
end
if HTresNew.StickFixedLSFNP >= HTresNew.CGmax
    ComplianceFlags.StickFixedLSFNP = true;
end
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
if HTresNew.ControlRotation <= HTresNew.CGmin
    ComplianceFlags.ControlRotation = true;
end
if HTresNew.ControlStall <= HTresNew.CGmin
    ComplianceFlags.ControlStall = true;
end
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

% %% Determine New HorizontalStabilityEffectiveness
% % Determine the location of the wing LEMAC 
% Wing = obj.Aircraft.findPart('MainWing');
% [MAC, MACpos] = Wing.meanAeroChord;
% LEMACorig = MACpos(1);
% 
% % determine how much the wing has been shifted from its original location
% WingShift = WingApex - Wing.Position(1);
% % move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
% LEMAC = LEMACorig + WingShift;
% 
% % Tail Arm [m]
% [Lh, ~] = GeometryEstimation.getTailArm(obj, WingApex);
% 
% % Determine new HTailEff
% HTeffNew = TailSize * Lh/AircraftData.MAC * CLa;
% 
% %% Determine Output
% % if strcmp(obj.Aircraft.Type, 'DUUC')|| strcmp(AircraftData.EngineType(1),'DuctedFan')
% %     Output = HTeffNew; % HTeff should be minimized
% % else
%     Output = TailSize; % Tail size should be minimized
% % end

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
    plot(ControlRotation,AircraftData.AreaRatio,'-','Color','r', 'DisplayName', 'Rotation takeoff')
    % Plot stability (including SM) for cruise
    plot(StickFixedNPSM,AircraftData.AreaRatio,'-','Color',colorvec(3,:), 'DisplayName', 'Stability cruise (power-off)')
    plot(StickFixedNPPSM, AircraftData.AreaRatio,'--','Color',colorvec(3,:), 'DisplayName', 'Stability cruise (power-on)')
    % And for takeoff
    plot(TSFNP,AircraftData.AreaRatio,'-','Color',colorvec(4,:),'DisplayName','Stability takeoff (power-off)')
    plot(TSFNPP,AircraftData.AreaRatio,'--','Color',colorvec(4,:),'DisplayName','Stability takeoff (power-on)')
    % And for landing
    plot(LSFNP,AircraftData.AreaRatio,'-','Color',colorvec(5,:),'DisplayName','Stability landing (power-off)')
    plot(LSFNPP,AircraftData.AreaRatio,'--','Color',colorvec(5,:),'DisplayName','Stability landing (power-on)')
    plot([CGminX(index) CGmaxX(index)],[TailSize TailSize],'ko-', 'DisplayName','CG Excursion')
    if strcmp(obj.Aircraft.Type, 'DUUC')
        plot([-1 3], [AreaRatioDes AreaRatioDes], 'k--', 'DisplayName', 'Design S_h/S')
    end         
    % Plot data points and hide the legend entries
    plot(HTresNew.StickFixedNPSM, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedNPPSM, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedTSFNP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedTSFNPP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedLSFNP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.StickFixedLSFNPP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.ControlStall, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.ControlStallP, TailSize, 'k*','HandleVisibility','off')
    plot(HTresNew.ControlRotation, TailSize, 'k*','HandleVisibility','off')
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
    plot(HTresNew.ControlRotation,0,'g^', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff')
    plot(HTresNew.StickFixedNPSM,0,'r^', 'MarkerSize', 10, 'DisplayName', strcat(['Neutral stability S.M. = ', num2str(Aero.SM)]));
    plot(HTresNew.StickFixedNPPSM,0,'r^', 'MarkerSize', 10,'MarkerFaceColor','r', 'DisplayName', strcat(['Neutral stability S.M. = ', num2str(Aero.SM),' (power-on)']));
    legend(gca,'show','Location','EastOutside');
    xlabel('x from LEMAC [x/MAC]');
    set(gca,'ytick',[])
    xlim([-0.2 1.2]);
    title(strcat(['MainWingXPosition = ', num2str(HTresNew.MainWingXnew)]));

    %% Trim Diagram Entries
    % Landing
    CM.Landing.CGmin    = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * ( CGminX(index) - Aero.XAC.Aircraft.Landing.Clean );
    CM.Landing.CGmax    = Aero.CMac.Aircraft.Landing + Aero.CLmax.Landing * ( CGmaxX(index) - Aero.XAC.Aircraft.Landing.Clean );
    CLh.Landing.CGmin   = CM.Landing.CGmin/(Aero.VhV^2 * TailSize * Lhnew.landing/MAC);
    CLh.Landing.CGmax   = CM.Landing.CGmax/(Aero.VhV^2 * TailSize * Lhnew.landing/MAC);
    CLh.Landing.Limit   = [-Aero.CLh.Landing Aero.CLh.Landing];   
    %-% POWER-ON LANDING
    CM.PowerOn.Landing.CGmin    = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * ( CGminX(index) - Aero.XAC.Aircraft.LandingPower);
    CM.PowerOn.Landing.CGmax    = Aero.CMac.Aircraft.LandingPower + Aero.CLmax.Landing * ( CGmaxX(index) - Aero.XAC.Aircraft.LandingPower);
    CLh.PowerOn.Landing.CGmin   = CM.PowerOn.Landing.CGmin/(Aero.VhVPower.Landing^2 * TailSize * Lhnew.poweron.landing/MAC);
    CLh.PowerOn.Landing.CGmax   = CM.PowerOn.Landing.CGmax/(Aero.VhVPower.Landing^2 * TailSize * Lhnew.poweron.landing/MAC);
    CLh.PowerOn.Landing.Limit   = [-Aero.CLh.Landing Aero.CLh.Landing]; 
    %-%
    
    CM.PowerOn.Takeoff.CGmin    = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * ( CGminX(index) - Aero.XAC.Aircraft.TakeoffPower);
    CM.PowerOn.Takeoff.CGmax    = Aero.CMac.Aircraft.TakeoffPower + Aero.CLmax.Takeoff * ( CGmaxX(index) - Aero.XAC.Aircraft.TakeoffPower);                     
                     

    % Required tail lift
     CLh.PowerOn.Takeoff.CGmin   = CM.PowerOn.Takeoff.CGmin/((xh-xg)/MAC*TailSize*Aero.VhVPower.Takeoff^2);
     CLh.PowerOn.Takeoff.CGmax   = CM.PowerOn.Takeoff.CGmax/((xh-xg)/MAC*TailSize*Aero.VhVPower.Takeoff^2);

     CLh.PowerOn.Takeoff.CGmin   = CM.PowerOn.Takeoff.CGmin/(Aero.VhVPower.Takeoff^2 * TailSize * Lhnew.poweron.takeoff/MAC);
    CLh.PowerOn.Takeoff.CGmax   = CM.PowerOn.Takeoff.CGmax/(Aero.VhVPower.Takeoff^2 * TailSize * Lhnew.poweron.takeoff/MAC);
     
     CLh.PowerOn.Takeoff.Limit   = [-Aero.CLh.Takeoff Aero.CLh.Takeoff];     

    
%     % Cruise
%     CM.Cruise.CGmin     = Aero.CMac.Aircraft.Cruise + Aero.CLmax.Clean * ( CGminX(index) - Aero.XAC.Aircraft.Cruise.Clean );
%     CM.Cruise.CGmax     = Aero.CMac.Aircraft.Cruise + Aero.CLmax.Clean * ( CGmaxX(index) - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.CGmin     = Aero.CMac.Aircraft.Cruise + Aero.CL.Cruise * ( CGminX(index) - Aero.XAC.Aircraft.Cruise.Clean );
    CM.Cruise.CGmax     = Aero.CMac.Aircraft.Cruise + Aero.CL.Cruise * ( CGmaxX(index) - Aero.XAC.Aircraft.Cruise.Clean );
    CLh.Cruise.CGmin    = CM.Cruise.CGmin/(Aero.VhV^2 * TailSize * Lhnew.cruise/MAC);
    CLh.Cruise.CGmax    = CM.Cruise.CGmax/(Aero.VhV^2 * TailSize * Lhnew.cruise/MAC);
    CLh.Cruise.Limit    = [-Aero.CLh.Cruise Aero.CLh.Cruise];    
    %-% Power-on cruise
%     CM.PowerOn.Cruise.CGmin     = Aero.CMac.Aircraft.CruisePower + Aero.CLmax.Clean * ( CGminX(index) - Aero.XAC.Aircraft.CruisePower);
%     CM.PowerOn.Cruise.CGmax     = Aero.CMac.Aircraft.CruisePower + Aero.CLmax.Clean * ( CGmaxX(index) - Aero.XAC.Aircraft.CruisePower);
    CM.PowerOn.Cruise.CGmin     = Aero.CMac.Aircraft.CruisePower + Aero.CL.Cruise * ( CGminX(index) - Aero.XAC.Aircraft.CruisePower);
    CM.PowerOn.Cruise.CGmax     = Aero.CMac.Aircraft.CruisePower + Aero.CL.Cruise * ( CGmaxX(index) - Aero.XAC.Aircraft.CruisePower);    
    CLh.PowerOn.Cruise.CGmin    = CM.PowerOn.Cruise.CGmin/(Aero.VhVPower.Cruise^2 * TailSize * Lhnew.poweron.cruise/MAC);
    CLh.PowerOn.Cruise.CGmax    = CM.PowerOn.Cruise.CGmax/(Aero.VhVPower.Cruise^2 * TailSize * Lhnew.poweron.cruise/MAC);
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

    xlabel('C_{L_{H}} [-]')
    vec_pos = get(get(gca, 'XLabel'), 'Position');
    set(get(gca, 'XLabel'), 'Position', vec_pos + [0 -0.15 0]);
    legend(ax1,'show','Location','SouthEast');
    legend(ax2,'show','Location','NorthEast');
    hold off
    
end
end

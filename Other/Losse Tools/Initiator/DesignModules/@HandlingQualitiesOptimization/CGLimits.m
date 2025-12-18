function [StickFixedNPSM,StickFixedNP,ControlStall,ControlTakeoffRotation,CGminX,CGmaxX] = CGLimits(obj,Aero,AircraftData,HT,LQR,CCD)
Wing = obj.Aircraft.findPart('MainWing');
MainGear = obj.Aircraft.findPart('landinggear');
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%% Determine the location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);
%% determine how much the wing has been shifted from its original location
WingShift = HT.Wing.Apex - Wing.Position(1);
%% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;
%% Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
Lh = HT.MAC_QCposition(1) - (LEMAC + 0.25*MAC);  
end
%% CG min and max values at current wing position based on fits made 
% during CG analysis with shifted wing giving current CG shift
CGminX = polyval(AircraftData.HTData.CGfit{1},HT.Wing.Apex)*ones(1,AircraftData.DataPoints);
CGmaxX = polyval(AircraftData.HTData.CGfit{2},HT.Wing.Apex)*ones(1,AircraftData.DataPoints);
%% Calculation of the limiting conditions for HT - Xplot methodology
switch AircraftData.EngineLocation
    case 'Main Wing'
       StickFixedNP = (Aero.XAC.Aircraft.Cruise + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - AircraftData.HTData.DEHDA.Jet) * (HT.Area/Wing.Area) * (Lh / MAC) * Aero.VhV)); 
    case 'Fuselage'
        % if the engines are mounted at the rear of the fuselage the factor (1-de/da) must be reduced by 10% - Torrenbeek pg 482
        StickFixedNP = (Aero.XAC.Aircraft.Cruise + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*(0.9*(1 - AircraftData.HTData.DEHDA.Jet) * (HT.Area/Wing.Area) * (Lh / MAC) * Aero.VhV));
end

%% For Augmented design the stability margin is set to 0, else is 10% MAC
if LQR || CCD
           StickFixedNPSM = StickFixedNP;
else
           StickFixedNPSM = StickFixedNP - Aero.SM;
end


%% maneuvre point limit: Torenbeek - CURRENTLY NOT USED!!!
StickFixedMP = StickFixedNPSM + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lh^2*Aero.CLa.Tail.Cruise)/(AircraftData.WeightResults.HarmonicMission.MTOM*MAC));

%% Control limits - Torenbeek Page 324
%% Control Stall
Aero.Cm4toCLmax.Landing = Aero.CMC4.Landing/(Aero.CL.Landing);                                                 
ControlStall = Aero.XAC.Aircraft.Landing.Clean - (Aero.CMac.Aircraft.Landing/(Aero.CL.Landing))+...
               (Aero.CLh/(Aero.CL.Landing))*(HT.Area/Wing.Area)*(Lh/MAC)*Aero.VhV;
%% JYB derivation 
% (Based on Torenbeek's components, rewritten to x_cg = function(Sh/S)
Xac = WingShift + LEMAC(1)+(MAC*0.25); % AC of wing only, which excludes fuselage+nacelle shift of AC
Xg = WingShift + MainGear{1,1}.Position(1);
Xh = Lh+Xac;
VsVr2 = (Aero.Velocity.VS.Takeoff/Aero.Velocity.VR.Takeoff)^2;
Cm = Aero.CMC4.Takeoff; % Only the wing component, fuselage+nacelle (not thrust) are also relevant
Clh_star = Aero.CLh + Aero.CLa.Tail.Takeoff * AircraftData.PitchRate.Takeoff*(Xh-Xg)/Aero.Velocity.VR.Takeoff;
ControlTakeoffRotation = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
                        + Clh_star*(Xh-Xg)*(HT.Area/Wing.Area)*Aero.VhV^2 ...  moment from tail lift (including upwash due to pitch rate)
                        + Aero.CL.Takeoff*VsVr2*(Xg-Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used)
                        - Cm*MAC) ... moment from pitching moment
                        / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
                        - LEMAC(1)) ...  subtract MAC location
                        / MAC; % Normalize with MAC
%% Draw the Xplot to check the results
switch AircraftData.EngineLocation
    case 'Main Wing'
       NeutralPoints = (Aero.XAC.Aircraft.Cruise + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - AircraftData.HTData.DEHDA.Jet) * AircraftData.AreaRatio * (Lh / MAC) * Aero.VhV)); 
    case 'Fuselage'
        % if the engines are mounted at the rear of the fuselage the factor (1-de/da) must be reduced by 10% - Torrenbeek pg 482
        NeutralPoints = (Aero.XAC.Aircraft.Cruise + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*(0.9*(1 - AircraftData.HTData.DEHDA.Jet) * (HT.Area/Wing.Area) * (Lh / MAC) * Aero.VhV));
end

% Adding the stability margin
NeutralPointsSM = NeutralPoints - Aero.SM;                                              
PointsControl = Aero.XAC.Aircraft.Landing.Clean - (Aero.CMac.Aircraft.Landing/(Aero.CL.Landing))+...
               (Aero.CLh/(Aero.CL.Landing))*AircraftData.AreaRatio*(Lh/MAC)*Aero.VhV;
PointsTakeoff = ((Aero.CL.Takeoff*(Xac-Xg) ... moment from wing lift
                        + Clh_star*(Xh-Xg)*AircraftData.AreaRatio*Aero.VhV^2 ...  moment from tail lift (including upwash due to pitch rate)
                        + Aero.CL.Takeoff*VsVr2*(Xg-Aero.ThrustWeight*AircraftData.ZT(1))... moment thrust offset (CLmax because T/W is used)
                        - Cm*MAC) ... moment from pitching moment
                        / (Aero.CL.Takeoff*VsVr2) ... factor of moment of weight (cg), so divides everything
                        - LEMAC(1)) ...  subtract MAC location
                        / MAC; % Normalize with MAC
fig = obj.Controller.getFigure(87);
set(fig,'Name','Stability scissor plot');
clf
plot(PointsControl,AircraftData.AreaRatio,'bx-')
hold on
plot(PointsTakeoff,AircraftData.AreaRatio,'gx-')
plot(NeutralPointsSM,AircraftData.AreaRatio,'rx-')
plot(NeutralPoints, AircraftData.AreaRatio,'x-')
plot([CGminX(1) CGmaxX(1)],[HT.Area/Wing.Area HT.Area/Wing.Area],'ko-')
legend('Control at stall','Control at takeoff','Neutral stability with margin', 'Neutral Stability','CG Shift','location','Best')
xlabel('x_{CG} from LEMAC [x/MAC]')
ylabel('S_h/S [-]')
grid on
end


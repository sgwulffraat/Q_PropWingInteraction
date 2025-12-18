function [Weight] = HTWeight(obj,HT,Fuselage,AircraftData)
%% Parameters needed for the calculations
Wing = obj.Aircraft.findPart('MainWing');
Tail = obj.Aircraft.findPart('HorizontalTail');
Kuht = 1.143; 
Wdesign = kg2lb(AircraftData.WeightResults.HarmonicMission.MTOM);
Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
     obj.Controller.getSetting('SafetyFactor');
span = m2ft(HT.Span);
Sht_imp = m2ft(HT.Area,2);       % Tail surface in imperial units
Scontrol = Sht_imp*0.2;          %Surface of the elevator as percentage of surface of the tail
%% Calculation of the updated tail arm
% Determine the location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);
% determine how much the wing has been shifted from its original location
WingShift = HT.Wing.Apex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;
% Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
Lh = m2ft(HT.MAC_QCposition(1) - (LEMAC + 0.25*MAC));   %This has to be updated to the actual MAC
%% Radius of Gyration - suggested by Raymer in "Aircraft Design: a conceptual approach"
Ky = 0.3 * Lh;
%% Diameter of fuselage at the horizontail tailplane
[X,Y,~] = Fuselage.getGeometry;
idx = floor(size(Y,1)/2);
DY = abs(Y(1:idx,:) - Y(end-idx+1:end,:));
width = max(DY);
FuselageWidthLE = width(find(X(1,:) > HT.LEPosition,1));
FuselageWidthTE = width(find(X(1,:) > HT.TEPosition,1));
Fw = m2ft((FuselageWidthLE+FuselageWidthTE)/2);
%% Obtain the Weight in Imperial Units - Select method
Method = obj.Controller.getSetting('C2WeightMethod');
if obj.Aircraft.ConfigurationParameters.CompositeStructures(3) == 1
    Kcomp = obj.Controller.getSetting('CompositeCorrection');
    Kcomp = Kcomp(3);
else
    Kcomp = 1;
end
tr              = m2ft(Tail.TcRatios(1,1)*HT.RootChord);
chord_mean      = m2ft(HT.Area/HT.Span);
DiveSpeedFactor = 1.25; % Ratio Dive speed and Cruise speed
CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
VD              =   ms2kts(DiveSpeedFactor*CruiseAirspeed); % Divespeed
switch Method
    case 'Raymer'
       Weight_imp = 0.0379*Kuht*(1+Fw/span)^-0.25 * Wdesign^0.639 * ...
             Nz^0.10 * Sht_imp^0.75 * Lh^-1.0 * Ky^0.704 * ...
             (cosd(HT.SweepsSC))^-1.0 * HT.AR^0.166 * (1+Scontrol/Sht_imp)^0.1;
    case 'GD'
        Weight_imp = Kcomp*0.0034*((Wdesign*Nz)^0.813*Sht_imp^0.584*...
                    (span/tr)^0.033 *(chord_mean/Lt)^0.28)^0.915;
    case 'Torenbeek'
        Weight_imp = Kcomp*Kuht*Sht_imp*(3.81*( (Sht_imp^0.2*VD)/(1000*sqrt(cosd(HT.SweepsSC)^0.5)) )-0.287);

end
%% Convert to Kg    
Weight = lb2kg(Weight_imp);
end


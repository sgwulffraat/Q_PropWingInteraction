% Digitized Roskam Figure 10.24
% Wing geometric dihedral contribution to 

function [WGDC] = FigWGDC(~,WingPart)

SweepMid = WingPart.SweepMid;
if SweepMid < 0
    SweepMid = 0;
end

Taper = WingPart.Tapers; 
TaperRef = [1;0.5;0];
SweepRef = [0;40;60];

%%  TaperRatio = 1
% Set-up curves
Curve1(1,:) = [-5.26E-06 -5.00E-05 -9.68E-05 -0.000134735 -0.000167835 -0.000193146 -0.000214564 -0.000232087 -0.000249611];
Curve1(2,:) = [-5.62E-06 -5.05E-05 -9.30E-05 -0.000127921 -0.000155179 -0.000178544 -0.000196067 -0.000209696 -0.000224299];
Curve1(3,:) = [-6.23E-06 -5.20E-05 -8.80E-05 -0.000112344 -0.000131815 -0.000146417 -0.000159073 -0.000164914 -0.000171729];
% Interpolate for given sweep
Curve1 = interp1(SweepRef,Curve1,SweepMid);
% Interpolate for Aspect Ratio
x = WingPart.AR;
xAxis = 0:1:8 ; 
WGDC(1,:) = interp1(xAxis,Curve1,x,'linear','extrap') ; 

%% TaperRatio = 0.5
% Set-up curves
Curve2(1,:) = [-3.95E-06 -4.84E-05 -9.57E-05 -0.00013125 -0.000161842 -0.000185526 -0.000207237 -0.000224013 -0.000239803];
Curve2(2,:) = [-3.95E-06 -4.79E-05 -9.08E-05 -0.000122368 -0.000148026 -0.00016875 -0.000189474 -0.000202303 -0.000214145];
Curve2(3,:) = [-3.95E-06 -4.74E-05 -8.29E-05 -0.000108553 -0.000127303 -0.000142105 -0.000151974 -0.000159868 -0.000164803];
% Interpolate for given sweep 
Curve2 = interp1(SweepRef,Curve2,SweepMid);
% Interpolate for Aspect Ratio        
WGDC(2,:) = interp1(xAxis,Curve2,x,'linear','extrap') ; 

%% TaperRatio = 0
% Set-up curves
Curve3(1,:) = [-2.93E-06 -5.08E-05 -8.70E-05 -0.000113355 -0.000134853 -0.000151466 -0.000167101 -0.000178827 -0.000187622];
Curve3(2,:) = [-2.93E-06 -4.58E-05 -8.00E-05 -0.000105537 -0.000125081 -0.000140717 -0.000154397 -0.000162215 -0.00017101];
Curve3(3,:) = [-2.93E-06 -3.91E-05 -7.23E-05 -9.09E-05 -0.000107492 -0.000117264 -0.000124104 -0.000130945 -0.000134853];
% Interpolate for given sweep 
Curve3 = interp1(SweepRef,Curve3,SweepMid);
% Interpolate for Aspect Ratio
WGDC(3,:) = interp1(xAxis,Curve3,x,'linear','extrap') ; 
%%
WGDC = interp1(TaperRef,WGDC,Taper); 

end
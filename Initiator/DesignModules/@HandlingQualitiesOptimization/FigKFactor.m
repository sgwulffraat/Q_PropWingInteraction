% Digitized Roskam Part VI Figure 8.13
% Correction factor for nonlinear behavior of plain flaps

function [K] = FigKFactor(obj,AircraftData,HT)
% Wing = obj.Aircraft.findPart('MainWing');
% [MAC, ~] = Wing.meanAeroChord;
CFC = AircraftData.Elevator.MeanChord/HT.MAC;
xAxis = [0.1;0.15;0.2;0.25;0.3;0.4;0.5];

% Set-up curves for interpolation
CorrelationCurve(1,:) = [1 0.997555	0.885086	0.655257	0.559902	0.511002	0.466993];
CorrelationCurve(2,:) = [1 0.997555	0.858191	0.635697	0.535452	0.471883	0.427873];
CorrelationCurve(3,:) = [1 1          0.843521	0.599022	0.508557	0.444988	0.396088];
CorrelationCurve(4,:) = [1 1.00244	0.794621	0.562347	0.471883	0.418093	0.371638];
CorrelationCurve(5,:) = [1 0.997555	0.760391	0.528117	0.444988	0.388753	0.344743];
CorrelationCurve(6,:) = [1 0.99511	0.687042	0.486553	0.408313	0.361858	0.320293];
CorrelationCurve(7,:) = [1 0.99511	0.633252	0.449878	0.378973	0.332518	0.298289];

% Interpolate for given CFC
CorrelationCurve = interp1(xAxis,CorrelationCurve,CFC,'linear','extrap') ;

% Interpolate for given flap deflection
x = 1;                                                       % in deg, Harcoded. This has to change
xAxis = 0:10:60 ; 
K = interp1(xAxis,CorrelationCurve,x,'linear','extrap') ;
end

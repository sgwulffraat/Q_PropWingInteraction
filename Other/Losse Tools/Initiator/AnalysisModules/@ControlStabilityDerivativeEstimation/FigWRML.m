% Digitized Roskam Figure 10.41
% Wing rolling moment due to yaw rate derivative: Lifting effect

function [WRML] = FigWRML(~,Wing)

Taper = Wing.Tapers;
SweepQC = Wing.SweepQC;

%% Part I: (x-axis Aspect Ratio, curve Taper Ratio)
% Set-up interpolation
ReferenceParameter = [0;0.25;0.5;1.0];
CorrelationCurve1(1,:) = [1	2.24051	2.77215	3.17722	3.48101	3.65823	3.81013	3.96203	3.98734	3.96203];
CorrelationCurve1(2,:) = [1.96203	3.1519	3.83544	4.31646	4.6962	5	5.20253	5.37975	5.43038	5.50633];
CorrelationCurve1(3,:) = [2.89873	4.49367	5.22785	5.70886	6.13924	6.41772	6.64557	6.77215	6.87342	6.92405];
CorrelationCurve1(4,:) = [3.96203	5.65823	6.49367	7.02532	7.4557	7.81013	7.98734	8.18987	8.31646	8.36709];

% Interpolate for given taper  
CorrelationCurve1 = interp1(ReferenceParameter,CorrelationCurve1,Taper,'spline','extrap');

% Interpolate for given AR
x = Wing.AR;
xAxis = 1:1:10 ; 
TaperRatioPoint = interp1(xAxis,CorrelationCurve1,x,'spline','extrap');

%% Part II (curve QuarterChordSweepAngle in deg)
% Set-up interpolation
ReferenceParameter = [0;15;30;45;60];
CorrelationCurve2(1,:) = [0.101263	0.149263	0.199789	0.246526	0.297053];
CorrelationCurve2(2,:) = [0.120211	0.178316	0.237684	0.298316	0.348842];
CorrelationCurve2(3,:) = [0.149263	0.221263	0.289474	0.365263	0.430947];
CorrelationCurve2(4,:) = [0.189684	0.275579	0.365263	0.453684	0.543368];
CorrelationCurve2(5,:) = [0.235158	0.342526	0.454947	0.568632	0.678526];

% Interpolate for given sweep 
CorrelationCurve2 = interp1(ReferenceParameter,CorrelationCurve2,SweepQC,'linear','extrap');

% Interpolate for given taper ratio point
y = TaperRatioPoint;
yAxis = 1:2:9 ; 
WRML = interp1(yAxis,CorrelationCurve2,y,'linear','extrap') ;
end
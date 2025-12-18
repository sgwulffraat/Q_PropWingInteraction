% Digitized Roskam Figure 10.42
% Effect of wing twist on rolling-moment-due-to-yaw-rate derivative

function [WTE] = FigWTE(~,Wing)

% Call taper
Taper = Wing.Tapers;
AR = Wing.AR;

% Set-up data/curves for interpolation 
ReferenceTaperRatio = [0;0.2;0.4];
CorrelationCurve(1,:) = [0.00135 0.00175 0.0021 0.0022 0.00215 0.0021 0.00215 0.00225 0.0026];
CorrelationCurve(2,:) = [0.00175 0.0022 0.0025 0.0028 0.0032 0.0032 0.00325 0.0034 0.0036];
CorrelationCurve(3,:) = [0.002 0.00245 0.0028 0.0032 0.0035 0.0036 0.00375 0.00395 0.0043];

% Interpolate for given taper
CorrelationCurve = interp1(ReferenceTaperRatio,CorrelationCurve,Taper,'linear','extrap');

% Interpolate for given AR
xAxis = 2:1:10 ; 
WTE = interp1(xAxis,CorrelationCurve,AR,'linear','extrap') ;
end
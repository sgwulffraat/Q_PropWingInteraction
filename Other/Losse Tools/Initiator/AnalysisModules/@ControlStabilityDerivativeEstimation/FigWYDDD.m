% Digitized Roskam Figure 10.45
% Wing yaw damping derivative: drag effect

function [WYDDD] = FigWYDDD(~,imp)

SweepQC = imp.EqWing.SweepQC;
AR = imp.EqWing.AR;
a = imp.xbar/imp.EqWing.MAC;                                              % Parameter
aref = [0;0.2;0.4] ;                                                        % Reference Parameter

%% Parameter a = 0 
% Set up curves for interpolation
SweepRef = [0;40;50;60] ;
Curve1(1,:) = [-0.595 -0.385 -0.33 -0.31 -0.3 -0.3 -0.29 -0.29];
Curve1(2,:) = [-0.595 -0.475 -0.45 -0.455 -0.455 -0.455 -0.455 -0.455 ];
Curve1(3,:) = [-0.705 -0.625 -0.63 -0.635 -0.645 -0.64 -0.65 -0.655];
Curve1(4,:) = [-1.01 -0.995 -1.025 -1.04 -1.055 -1.075 -1.075 -1.08];       

% Interpolate for given SweepQC
Curve1 = interp1(SweepRef,Curve1,SweepQC,'linear','extrap');

% Interpolate for given AR
xAxis1 = 1:1:8 ;
WYDDD(1,:) = interp1(xAxis1,Curve1,AR,'linear','extrap') ;

%% Parameter a = 0.2
% Set up curves for interpolation
Curve2(1,:) = [-0.733884 -0.436364 -0.366942 -0.33719 -0.317355 -0.322314 -0.312397 -0.302479];
Curve2(2,:) = [-0.743802 -0.500826 -0.461157 -0.461157 -0.456198 -0.461157 -0.471074 -0.476033];
Curve2(3,:) = [-0.793388 -0.634711 -0.624793 -0.619835 -0.624793 -0.639669 -0.649587 -0.654545];
Curve2(4,:) = [-1.07603 -0.966942 -0.986777 -1.01157 -1.02149 -1.0314 -1.04132 -1.05124];       

% Interpolate for given SweepQC
Curve2 = interp1(SweepRef,Curve2,SweepQC,'linear','extrap');

% Interpolate for given AR
WYDDD(2,:) = interp1(xAxis1,Curve2,AR,'linear','extrap') ;
    
%% Parameter 0.4
% Set up curves for interpolation
Curve3(1,:) = [-0.967901 -0.528395 -0.414815 -0.375309 -0.340741 -0.330864 -0.320988 -0.325926];
Curve3(2,:) = [-1.00741 -0.54321 -0.483951 -0.469136 -0.454321 -0.459259 -0.459259 -0.464198];
Curve3(3,:) = [-0.997531 -0.671605 -0.607407 -0.622222 -0.637037 -0.641975 -0.641975 -0.646914];
Curve3(4,:) = [-1.18519 -0.948148 -0.97284 -0.997531 -1.00741 -1.00741 -1.01728 -1.03704];       

% Interpolate for given SweepQC
Curve3 = interp1(SweepRef,Curve3,SweepQC,'linear','extrap');

% Interpolate for given AR
WYDDD(3,:) = interp1(xAxis1,Curve3,AR,'linear','extrap') ;

%% Get WYDDD
WYDDD = interp1(aref,WYDDD,a,'linear','extrap');
end
% Digitized Roskam Figure 4.2
% Lifting surface correction factor

function [RLS] = FigRLS(obj,Aero,WingSweepLE)
% Reference graph 
ReferenceParameter = [0.25;0.6;0.8;0.9];

CorrelationCurve(1,:) = [0.809009	0.84985	0.885886	0.926727	0.96036	1.0012	1.02763	1.04925	1.05886	1.06366	1.06847];
CorrelationCurve(2,:) = [0.885886	0.921922	0.96036	1.0012	1.04444	1.07808	1.11171	1.12853	1.14054	1.14535	1.15015];
CorrelationCurve(3,:) = [1.0036	1.03964	1.07327	1.11411	1.14775	1.18138	1.21261	1.23904	1.24625	1.25826	1.26306];
CorrelationCurve(4,:) = [1.0973	1.13574	1.17177	1.20541	1.23904	1.27508	1.3039	1.33033	1.34474	1.35435	1.35916];

% interpolation for Mach
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,Aero.Mach.Cruise,'linear','extrap');

% Interpolate for sweep                                                     %CHECK: Sweep Leading Edge is now chosen, while it should be sweep at max t/c!
x = cosd(WingSweepLE);
xAxis = 0.5:0.05:1.0 ;
RLS = interp1(xAxis,CorrelationCurve,x,'linear','extrap');
end
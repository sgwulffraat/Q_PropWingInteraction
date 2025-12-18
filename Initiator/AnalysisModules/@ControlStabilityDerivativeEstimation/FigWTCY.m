% Digitized Roskam Figure 10.37
% Effect of win twist on Cnp

function [WTCY] = FigWTCY(~,Wing)

Taper = Wing.Tapers;                                                        % Call Taper

% Reference graph 
ReferenceParameter = [0;0.2;0.4;0.6;0.8;1.0];

CorrelationCurve(1,:) = [-2.55E-05	0.000140886	0.000271 0.000376906 0.000485839	0.000576616	0.000664367	0.000752118	0.000836843	0.000912491	0.00098];
CorrelationCurve(2,:) = [-0.000545994	-0.000306947	-9.51E-05	8.04E-05	0.000237715	0.000364803	0.000494916	0.000609901	0.000724885	0.00082474	0.00087618];
CorrelationCurve(3,:) = [-0.000772936 -0.000515735	-0.000303922	-0.00011329	5.92E-05	0.00020443	0.000331518	0.000458606	0.000582668	0.000700678	0.000818688];
CorrelationCurve(4,:) = [-0.000866739	-0.000645848	-0.000446139	-0.000258533	-9.21E-05	6.52E-05	0.000201404	0.000331518	0.00045558	0.000579642	0.0006916];
CorrelationCurve(5,:) = [-0.000950947	-0.000730574	-0.000552046	-0.000379569	-0.0002313	-9.82E-05	1.69E-06	0.000113653	0.000222585	0.000319414	0.000410191];
CorrelationCurve(6,:) = [-0.001000000	-0.000778988	-0.000621641	-0.000500605	-0.000379569	-0.000276688	-0.000188937	-0.000110264	-2.55E-05	4.71E-05	0.000104575];

% interpolate for given taper
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,Taper,'spline','extrap');

% Interpolate for given aspect ratio
AR = Wing.AR;
xAxis = 2:1:12 ; 
WTCY = interp1(xAxis,CorrelationCurve,AR,'spline','extrap') ;
end
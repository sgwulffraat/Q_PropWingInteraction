% Digitized Roskam Figure 10.29
% Effect of fuselage Reynold's number on wing-fuselage directional stability

function [KR] = FigKR(~,aero,Fuselage)

% Determine fuselage Reynolds number
rho = aero.rho;
V = aero.V;
mu = aero.mu;
lf = Fuselage.Length;
Re_f = (rho*V*lf/mu)*10^-6;

% Set up the curves for interpolation
xAxis = [1 2 3 4 5 6 7 8 9 10 20 30 40 50 60 70 80 90 100 200 300];
Curve = [1 1.14 1.22 1.28 1.325 1.36 1.4 1.425 1.45 1.475 1.62 1.7 1.75 1.8 1.84 1.875 1.9 1.92 1.94 2.08 2.16] ;

% Interpolate for given Reynolds number
KR = interp1(xAxis,Curve,Re_f,'spline','extrap');
end
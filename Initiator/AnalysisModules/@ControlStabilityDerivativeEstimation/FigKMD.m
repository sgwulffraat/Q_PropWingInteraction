% Digitized Roskam Figure 10.25
% Compressibility correction to wing dihedral

function [KMD] = FigKMD(~,WingPart,Mach)

a = WingPart.AR/cosd(WingPart.SweepMid);                                    % Parameter
aRef = [2;4;6;8;10];                                                        % Reference Parameter

% Set-up data curves
Curve(1,:) = [1 1.001 1.008 1.012 1.01633 1.01959 1.02286 1.02939 1.03918 1.04898 1.06367];
Curve(2,:) = [1 1.003 1.011 1.018 1.03102 1.04245 1.06367 1.08327 1.11918 1.15673 1.20082];
Curve(3,:) = [1 1.005 1.014 1.024 1.04102 1.06545 1.09959 1.14367 1.19755 1.27265 1.36735];
Curve(4,:) = [1 1.007 1.017 1.030 1.05103 1.08533 1.12000 1.17900 1.26449 1.39511 1.52245];
Curve(5,:) = [1 1.009 1.020 1.036 1.06204 1.09633 1.14367 1.21878 1.31673 1.49633 1.66286];

% Interpolate for parameter (a)
Curve = interp1(aRef,Curve,a,'spline','extrap') ;

% % Interpolate for parameter (x0
x = Mach*cosd(WingPart.SweepMid);
xAxis = 0:0.1:1 ; 
KMD = interp1(xAxis,Curve,x);
end
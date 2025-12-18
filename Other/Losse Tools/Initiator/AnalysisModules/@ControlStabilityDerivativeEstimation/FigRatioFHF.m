% Digitized Roskam Part VI Figure 10.15
% Ratio of vertical tail Aspect Ratio in presence of fuselage and
% horizontal tail to that in presence of fuselage alone

function [Ratio_FHF] = FigRatioFHF(~,imp)
% parameter accounting for relative positions of the horizontal and vertical tails
aref = [0.5;0.6;0.7;0.8];
x = imp.HTail.AC(1)-imp.VTail.MACLE(1);
a = x/imp.VTail.MeanChord;

% Set-up curves for interpolation
Curve(1,:) = [1.0445 0.977989 0.936817 0.882977 0.863975 0.848139 0.867142 0.927316 1.0445 1.27886 1.69058] ;
Curve(2,:) = [1.13951 1.06033 0.993824 0.943151 0.901979 0.882977 0.892478 0.946318 1.073 1.29786 1.67791] ;
Curve(3,:) = [1.21235 1.12367 1.05083 0.981156 0.930483 0.905146 0.920982 0.971655 1.092 1.3137 1.68741] ;
Curve(4,:) = [1.28203 1.17751 1.08884 1.01916 0.955819 0.927316 0.936817 0.993824 1.11417 1.34537 1.68424] ;

% Interpolate for given parameter 'a'
Curve = interp1(aref,Curve,a,'linear','extrap');

% Interpolate for given (zh/bv)
zh = -(imp.HTail.Position(3)-imp.VTail.Position(3)) ;
x =  zh/imp.VTail.Span ;
xaxis = 0:-0.1:-1 ;
Ratio_FHF = interp1(xaxis,Curve,x,'linear','extrap');
end
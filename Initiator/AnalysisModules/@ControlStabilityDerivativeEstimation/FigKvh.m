% Digitized Roskam Part VI Figure 10.16
% Factor which accounts for relative size of horizontal and vertical tail

function [Kvh] = FigKvh(~,imp)
% x axis represents Sh/Sv (Horizontal tail area/Vertical tail area)
Curve = [0.00394737 0.272368 0.505263 0.698684 0.825 0.919737 0.986842 1.03816 1.07368 1.10526 1.12895] ;
xaxis = 0:0.2:2 ; 
x = imp.HTail.Area/imp.VTail.Area ; 
Kvh = interp1(xaxis,Curve,x,'spline','extrap');
end
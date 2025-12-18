% Digitized Roskam Figure 10.23 
% Wing aspect ratio contribution to rolling moment due to sideslip

function [WARC] = FigWARC(~,WingPart)

% Call taper
Taper = WingPart.Tapers; 

% Set up reference curves
TaperRef = [0;0.5;1.0];
CorrelationCurve(1,:) = [-0.00567742 -0.00232258 -0.00103226 -0.000483871 -9.68E-05 -3.58E-18 0.000322581 0.000419355] ;
CorrelationCurve(2,:) = [-0.00812903 -0.00403226 -0.00235484 -0.00148387 -0.001 -0.000677419 -0.000322581 -0.00016129] ;
CorrelationCurve(3,:) = [-0.0115484 -0.00612903 -0.00377419 -0.00254839 -0.00187097 -0.0013871 -0.00112903 -0.000903226] ;

% Interpolate for given taper
CorrelationCurve = interp1(TaperRef,CorrelationCurve,Taper,'spline');

% Interpolate for given AR
x = WingPart.AR ;
xAxis = 1:1:8 ; 
WARC = interp1(xAxis,CorrelationCurve,x,'linear','extrap') ;
end
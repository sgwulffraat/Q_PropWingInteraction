% Digitized Roskam Figure 8.67 
% Wing upwash gradient correlation

function [UGC] = FigUGC(obj,AspectRatio,distance)

ReferenceAspectRatio = [4.0;6.0;9.0;12.0];

    CorrelationCurve(1,:) = [1.06153 0.548839 0.314922 0.193158 0.125866 0.100232 0.0681883 0.0617797 0.0521666 0.0489623];

    CorrelationCurve(2,:) = [1.13844 0.683422 0.404644 0.27647 0.196362 0.148297 0.116253 0.0970274 0.0874144 0.0874144] ;

    CorrelationCurve(3,:) = [1.30827 0.789165 0.487957 0.343762 0.25404 0.199566 0.15791 0.141888 0.129071 0.122662]   ;

    CorrelationCurve(4,:) = [1.37235 0.875682 0.558452 0.388622 0.298901 0.238018 0.199566 0.173932 0.161114 0.145092];

CorrelationCurve = interp1(ReferenceAspectRatio,CorrelationCurve,AspectRatio,'linear','extrap');

% distance forward of quarter chord point 
CanardPoint = distance ;
xAxis = 0.2:0.2:2 ; 
DesiredAxisPoints = 0.2:0.05:2 ;
DesiredCurvePoints = interp1(xAxis,CorrelationCurve,DesiredAxisPoints,'linear','extrap') ;

[~,T] = min(abs(CanardPoint-DesiredAxisPoints));
SL = DesiredAxisPoints(T);
row = find(DesiredAxisPoints==SL) ;

UGC = DesiredCurvePoints(row) ;
end
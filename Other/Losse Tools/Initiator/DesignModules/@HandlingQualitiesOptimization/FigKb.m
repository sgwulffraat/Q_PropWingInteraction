% Digitized Roskam Part VI Figure 8.52
% Effect of taper ratio and flap span on Kb

function [Kb] = FigKb(obj,AircraftData,HT)
TailTaper = HT.Taper;
ReferenceTaperRatio = [0;0.5;1.0] ;
CorrelationCurve(1,:) = [0 0.153316 0.295435 0.431094 0.55168 0.663652 0.767011 0.855297 0.930663 0.975883 1];
CorrelationCurve(2,:) = [0 0.133936 0.265289 0.390181 0.508613 0.620586 0.730405 0.825151 0.904823 0.96727 1];
CorrelationCurve(3,:) = [0 0.12317 0.241602 0.360034 0.472007 0.592593 0.695952 0.797158 0.881137 0.94789 1];

CorrelationCurve = interp1(ReferenceTaperRatio,CorrelationCurve,TailTaper,'linear','extrap') ;

x1 = AircraftData.Elevator.Eta_in ;
x2 = AircraftData.Elevator.Eta_out ;
xAxis = 0:0.1:1 ; 
DesiredAxisPoints = 0:0.05:1 ;
DesiredCurvePoints = interp1(xAxis,CorrelationCurve,DesiredAxisPoints,'linear','extrap') ;

[~,T1] = min(abs(x1-DesiredAxisPoints));
SL1 = DesiredAxisPoints(T1);
row1 = find(DesiredAxisPoints==SL1) ;
Kb1 = DesiredCurvePoints(row1) ;

[~,T2] = min(abs(x2-DesiredAxisPoints));
SL2 = DesiredAxisPoints(T2);
row2 = find(DesiredAxisPoints==SL2) ;
Kb2 = DesiredCurvePoints(row2) ;

Kb = Kb2-Kb1 ;

end
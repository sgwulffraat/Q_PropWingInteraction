% Digitized Roskam Figure 8.53
% Effect of aspect ratio and chord ratio on 3D rudder effectiveness

function [ARCRE] = FigARCRE(obj,HT,AircraftData)
% Wing = obj.Aircraft.findPart('MainWing');
% [MAC, ~] = Wing.meanAeroChord;
% Get the parameter from first graph 
Curve = [0	0.53617	0.744681	0.876596	0.957447	1] ;
x1 = AircraftData.Elevator.MeanChord/HT.MAC;
xAxis1 = 0:0.2:1 ; 
DesiredAxisPoints1 = 0:0.05:1 ;
DesiredCurvePoints1 = interp1(xAxis1,Curve,DesiredAxisPoints1) ;

[~,T1] = min(abs(x1-DesiredAxisPoints1));
SL1 = DesiredAxisPoints1(T1);
row1 = find(DesiredAxisPoints1==SL1) ;

Parameter = DesiredCurvePoints1(row1) ;

% Main graph 

ReferenceParameter = 0.1:0.1:1 ;

    CorrelationCurve(1,:) = [1.9966	1.9966	1.78189	1.57568	1.45876	1.38223	1.32483	1.28019	1.24617	1.22066	1.20153];

    CorrelationCurve(2,:) = [1.9966	1.73724	1.48427	1.3716	1.29294	1.2398	1.1994	1.17389	1.15689	1.14413	1.13776];

    CorrelationCurve(3,:) = [1.99447	1.51828	1.34609	1.25893	1.19515	1.16327	1.13776	1.12287	1.11012	1.09949	1.09736];

    CorrelationCurve(4,:) = [1.9966	1.38861	1.2483	1.18027	1.14413	1.1165	1.09949	1.08886	1.07611	1.07185	1.0676];

    CorrelationCurve(5,:) = [1.6756	1.28656	1.17602	1.1335	1.09736	1.08036	1.0676	1.06335	1.05697	1.05272	1.0506];

    CorrelationCurve(6,:) = [1.47151	1.20791	1.12925	1.09311	1.07398	1.05697	1.0506	1.03997	1.03784	1.03571	1.03146];

    CorrelationCurve(7,:) = [1.34821	1.14413	1.09099	1.06335	1.04634	1.03997	1.02934	1.02934	1.02509	1.02296	1.02509];

    CorrelationCurve(8,:) = [1.19303	1.09311	1.05485	1.03784	1.02509	1.02296	1.01658	1.01446	1.01446	1.01233	1.01233];
    
    CorrelationCurve(9,:) = [1.10587	1.04422	1.02934	1.01871 1.0017 1.0017 1.0017 1.0017 1.0017 1.0017 1.0017];

    CorrelationCurve(10,:) = [1.0017	1.0017	1.0017	1.0017	0.999575	0.999575	1.0017	0.997449	0.999575	0.999575	0.999575];
    
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,Parameter,'linear','extrap');

x = HT.AR;
xAxis = 0:1:10 ; 
DesiredAxisPoints = 0:0.5:10 ;
DesiredCurvePoints = interp1(xAxis,CorrelationCurve,DesiredAxisPoints) ;

[~,T] = min(abs(x-DesiredAxisPoints));
SL = DesiredAxisPoints(T);
row = find(DesiredAxisPoints==SL) ;

ARCRE = DesiredCurvePoints(row) ;

end
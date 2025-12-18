% Digitized Roskam Figure 10.26
% Contribution of wing twist to rolling moment due to sideslip

% 15-02-2016: Note by D.Decloedt
% Interpolation is not executed correctly: CorrelationCurve Datapoints do
% not correspond to the same Aspect Ratios. The effect of this correction
% factor however, is very small: 2-4*10^-5 --> Therefore left as it is for
% now due to time restrictions
function [WTC] = FigWTC(~,WingPart)

Taper = prod(WingPart.Tapers); 
AR = WingPart.AR;

ReferenceTaperRatio = [0;0.4;0.6;0.8];

    CorrelationCurve(1,:) = [-1.89E-05 -2.22E-05 -2.37E-05 -2.31E-05 -2.27E-05 -2.40E-05 -2.60E-05 -2.86E-05 -3.26E-05];

    CorrelationCurve(2,:) = [-2.21E-05 -2.87E-05 -3.24E-05 -3.36E-05 -3.39E-05 -3.42E-05 -3.50E-05 -3.70E-05 -4.13E-05];

    CorrelationCurve(3,:) = [-2.36E-05 -3.04E-05 -3.37E-05 -3.51E-05 -3.68E-05 -3.68E-05 -3.76E-05 -4.01E-05 -4.29E-05];
    
    CorrelationCurve(4,:) = [-2.36E-05 -3.04E-05 -3.37E-05 -3.51E-05 -3.68E-05 -3.68E-05 -3.76E-05 -4.01E-05 -4.29E-05];

CorrelationCurve = interp1(ReferenceTaperRatio,CorrelationCurve,Taper);

x = AR;
xAxis = 3:1:11 ; 
DesiredAxisPoints = 3:0.2:11 ;
DesiredCurvePoints = interp1(xAxis,CorrelationCurve,DesiredAxisPoints) ;

[~,T] = min(abs(x-DesiredAxisPoints));
SL = DesiredAxisPoints(T);
row = find(DesiredAxisPoints==SL) ;

WTC = DesiredCurvePoints(row) ;
end
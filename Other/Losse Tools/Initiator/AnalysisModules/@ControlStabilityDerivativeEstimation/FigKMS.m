% Digitized Roskam Figure 10.21
% Compressibility correciton to wing sweep 

function [KMS] = FigKMS(~,Wing,Mach)

AR = Wing.AR;
SweepMid = mean(Wing.SweepMid);

% Reference graph 
ReferenceParameter = [2;3;4;5;6;8;10];
% Get Data
CorrelationCurve(1,:) = [1 1 1 1 1 1 1 1 0.99 0.97];
CorrelationCurve(2,:) = [1 1 1 1.0065 1.0135 1.02 1.03 1.04 1.044 1.042];
CorrelationCurve(3,:) = [1 1.01 1.02 1.03 1.045 1.06 1.075 1.09 1.1 1.1];
CorrelationCurve(4,:) = [1 1.015 1.03 1.045 1.06 1.09 1.12 1.17267 1.21216 1.21611];
CorrelationCurve(5,:) = [1 1.012 1.035 1.046 1.075 1.12923 1.18847 1.25758 1.33065 1.47];
CorrelationCurve(6,:) = [1 1.02 1.04 1.08 1.12725 1.19044 1.27733 1.40964 1.58934 1.9];
CorrelationCurve(7,:) = [1. 1.03 1.06 1.09 1.16082 1.24376 1.36224 1.55972 1.81445 2.4];
    
parameter = AR/cosd(SweepMid);

%Interpolate for given parameter
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,parameter,'spline','extrap');
x = Mach*cosd(SweepMid);
xAxis = 0.1:0.1:1;
KMS = interp1(xAxis,CorrelationCurve,x);

end
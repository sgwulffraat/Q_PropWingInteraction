% Digitized Roskam Figure 10.43
% Effect of symmetric flap deflection on Clr

function [SFDCR] = FigSFDCR(~,Wing,Flap)
% Call parmeters
AR = Wing.AR;
Taper = Wing.Tapers;

%% Part I
% Set-up curves for interpolation
ReferenceParameter = [0;0.2;1.0];
CorrelationCurve1(1,:) = [1.06522	2.02174	3.26087	4.45652	5.73913	6.32609	6	4.36957	2.56522	1.28261	1.04348];
CorrelationCurve1(2,:) = [1.08696	2.63043	4.02174	5.32609	6.3913	6.86957	6.52174	5.52174	4.34783	2.71739	1.04348];
CorrelationCurve1(3,:) = [1.1087	2.84783	4.6087	6	7	7.54348	7.23913	6.19565	4.80435	3.21739	1.06522];

% Interpolate for given taper
CorrelationCurve1 = interp1(ReferenceParameter,CorrelationCurve1,Taper);

% Interpolate for given inboard/outboard position
xAxis = 0:0.1:1.0 ; 
xin = Flap.Eta_in;
xout = Flap.Eta_out;
TaperRatioPointIn = interp1(xAxis,CorrelationCurve1,xin) ;
TaperRatioPointOut = interp1(xAxis,CorrelationCurve1,xout) ;

%% Part II (curve Aspect Ratio)
% Set-up curves for interpolation
ReferenceParameter2 = [1;2;3;4;6;8;10];
CorrelationCurve2(1,:) = [6.64E-05	0.000553097	0.00103982	0.00165929	0.00221239];
CorrelationCurve2(2,:) = [2.21E-05	0.000862832	0.00170354	0.00261062	0.00345133];
CorrelationCurve2(3,:) = [6.64E-05	0.00112832	0.00225664	0.00338496	0.0045354];
CorrelationCurve2(4,:) = [6.64E-05	0.00141593	0.00280973	0.00424779	0.00559735];
CorrelationCurve2(5,:) = [4.42E-05	0.00172566	0.00349558	0.00526549	0.00699115];
CorrelationCurve2(6,:) = [6.64E-05	0.0020354	0.00402655	0.00603982	0.0080531];
CorrelationCurve2(7,:) = [8.85E-05	0.00238938	0.00471239	0.00705752	0.00938053];    

% Interpolate for given taper
CorrelationCurve2 = interp1(ReferenceParameter2,CorrelationCurve2,AR,'spline','extrap');

% Interpolate for given taperratio point inboard and outboard
yAxis = 1:2:9 ; 
SFDCR_in = interp1(yAxis,CorrelationCurve2,TaperRatioPointIn) ;
SFDCR_out = interp1(yAxis,CorrelationCurve2,TaperRatioPointOut) ;

%Take the difference
SFDCR = abs(SFDCR_out-SFDCR_in);

end
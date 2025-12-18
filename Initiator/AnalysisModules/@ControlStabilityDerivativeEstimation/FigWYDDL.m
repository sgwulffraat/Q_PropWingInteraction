% Digitized Roskam Figure 10.44
% Wing yaw damping derivative: lifting effect

function [WYDDL] = FigWYDDL(~,imp)

a = imp.xbar/imp.EqWing.MAC;
SweepQC = imp.EqWing.SweepQC;
Taper = imp.EqWing.Tapers;
AR= imp.EqWing.AR;

%% a == 0
% Part I
% Set up the curves for interpolation
aref1 = [0;40;50;60];
CorrelationCurve1(1,:) = [0.6 1.6 2 2.25 2.4 2.5 2.6 2.6 2.6 2.6];
CorrelationCurve1(2,:) = [1.3 2 2.3 2.5 2.65 2.75 2.8 2.8 2.8 2.8];
CorrelationCurve1(3,:) = [2.11628 2.46512 2.65116 2.7907 2.88372 2.93023 2.97674 3 3 3];
CorrelationCurve1(4,:) = [4.44186 4.06977 3.90698 3.7907 3.7907	3.76744	3.76744	3.76744	3.7907 3.76744];

% Interpolate for given sweepQC
CorrelationCurve1 = interp1(aref1,CorrelationCurve1,SweepQC,'linear','extrap');

% Interpolate for given Aspect Ratio
xAxis1 = 1:1:10 ; 
TaperRatioPoint1 = interp1(xAxis1,CorrelationCurve1,AR,'linear','extrap') ;

% Part II
% Set-up the curves for interpolation
aref2 = [0;1.0];
CorrelationCurve2(1,:) = [-0.0833 -0.033 0.0166	0.0666	0.12];
CorrelationCurve2(2,:) = [-0.1 -0.05 0	0.05 0.01];

% Interpolate for given taper
CorrelationCurve2 = interp1(aref2,CorrelationCurve2,Taper,'linear','extrap');

% Interpolate for given taper ratio point
yAxis2 = 1:1:5 ; 
WYDDL(1,:) = interp1(yAxis2,CorrelationCurve2,TaperRatioPoint1,'linear','extrap') ;

%% Parameter 0.2
% Part I
% Set up the curves for interpolation
CorrelationCurve3(1,:) = [1.65      1.9     2.10588	2.27059	2.36471	2.45882	2.55294	2.62353	2.64706	2.64706];
CorrelationCurve3(2,:) = [2.41176	2.41176	2.50588	2.62353	2.67059	2.69412	2.71765	2.74118	2.74118	2.76471];
CorrelationCurve3(3,:) = [3.70588	3.07059	2.92941	2.90588	2.85882	2.83529	2.81176	2.83529	2.83529	2.88235];

% Match last curve to the others
Curve3 = [4.95294	4.31765	4.12941	4.08235	4.08235	4.10588	4.08235	4.08235	4.10588];
xAxis3 = 2:1:10 ; 
CorrelationCurve3(4,:) = interp1(xAxis3,Curve3,xAxis1,'linear','extrap');

% Interpolate for given sweepQC  
CorrelationCurve3 = interp1(aref1,CorrelationCurve3,SweepQC,'linear','extrap');

% Interpolate for given Aspect Ratio
TaperRatioPoint2 = interp1(xAxis1,CorrelationCurve3,AR,'linear','extrap') ;

% Part II
% Interpolate for given taper ratio point
WYDDL(2,:) = interp1(yAxis2,CorrelationCurve2,TaperRatioPoint2,'linear','extrap') ;

%% Parameter 0.4
% Part I
% Set up the curves for interpolation
CorrelationCurve5(1,:) = [1.30058	1.71676	2.01734	2.27168	2.43353	2.52601	2.6185	2.64162	2.6185	2.64162];
CorrelationCurve5(2,:) = [3.82081	2.84971	2.7341	2.71098	2.7341	2.7341	2.80347	2.89595	3.01156	3.10405];

% Match last 2 curves data to the others
Curve5(1,:) = [3.82081	3.45087	3.3815	3.33526	3.33526	3.33526	3.33526	3.33526	3.3815];
Curve5(2,:) = [6.2  	5.2 	4.63006	4.39884	4.23699	4.21387	4.21387	4.23699	4.28324];
CorrelationCurve5(3,:) = interp1(xAxis3,Curve5(1,:),xAxis1,'linear','extrap');
CorrelationCurve5(4,:) = interp1(xAxis3,Curve5(2,:),xAxis1,'linear','extrap');

% Interpolate for given SweepQC
CorrelationCurve5 = interp1(aref1,CorrelationCurve5,SweepQC,'linear','extrap');

% Interpolate for given Aspect Ratio
TaperRatioPoint3 = interp1(xAxis1,CorrelationCurve5,AR,'linear','extrap') ;

% Part II
% Interpolate for given taper ratio point
WYDDL(3,:) = interp1(yAxis2,CorrelationCurve2,TaperRatioPoint3,'linear','extrap') ;

%% Interpolate for parameter a
Referencexc = [0;0.2;0.4];
WYDDL = interp1(Referencexc,WYDDL,a,'linear','extrap') ;
end
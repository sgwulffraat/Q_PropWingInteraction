% Digitized Roskam Figure 10.38
% Effect of symmetrical flap deflection on Cnp

function [SFDCY] = FigSFDCY(~,Wing,Flap)

Parameter = Flap.Span/Wing.Span ;
AR = Wing.AR;
Taper = Wing.Tapers;
ReferenceParameter = [0.4;0.6;0.8];

% Reference graph 
ReferenceTaperRatio = [0;0.2;0.4;0.6;1.0];

%% taper == 0.4
% Get data from curves
Curve1(1,:) = [0.000112195	0.000243902	0.000478049	0.000712195	0.00101951	0.00122439	0.00134146	0.00138537	0.00138537];
Curve1(2,:) = [-0.000282927	-0.000107317	0.000170732	0.000463415	0.000741463	0.000960976	0.00113659	0.00123902	0.00126829];
Curve1(3,:) = [-0.000619512	-0.000443902	-0.000195122	8.29E-05	0.000434146	0.000682927	0.000887805	0.00103415	0.00110732];
Curve1(4,:) = [-0.000765854	-0.000634146	-0.000370732	-7.80E-05	0.000243902	0.000507317	0.000726829	0.000858537	0.000946341];
Curve1(5,:) = [-0.000868293	-0.000721951	-0.000487805	-0.000195122	5.37E-05	0.000243902	0.000360976	0.000419512	0.000492683];

% Interpolate for given taper
Curve1 = interp1(ReferenceTaperRatio,Curve1,Taper,'linear','extrap');
 
% Extrapolate to let curve run from A=3 to A=11
xAxis = [3.5;4;5;6;7;8;9;10;11] ; 
DesiredAxisPoints = 3:1:11 ;
Curve(1,:) = interp1(xAxis,Curve1,DesiredAxisPoints,'linear','extrap') ;

%SFDCY(1,:) = DesiredCurvePoints(row) ;

%% taper == 0.6
% Get data from curves
Curve2(1,:) = [0.000649446	0.000837638	0.00098155	0.00111439	0.00120295	0.00131365	0.00144649	0.00160148	0.00176753];
Curve2(2,:) = [0.000261993	0.000472325	0.000671587	0.000859779	0.00100369	0.00111439	0.0012583	0.00141328	0.00160148];
Curve2(3,:) = [-9.23E-05	0.000173432	0.000383764	0.000571956	0.000715867	0.000881919	0.0010369	0.00122509	0.00141328];
Curve2(4,:) = [-0.000324723	-7.01E-05	0.000162362	0.000350554	0.000516605	0.000660517	0.000826568	0.00100369	0.00122509];
Curve2(5,:) = [-0.000457565	-0.000214022	-3.69E-05	0.000151292	0.000284133	0.000372694	0.000494465	0.000627306	0.000782288];

% Interpolate for given taper    
Curve(2,:) = interp1(ReferenceTaperRatio,Curve2,Taper,'linear','extrap');

%% taper == 0.8
% Get data from curves
Curve3(1,:) = [0.000266187	0.000266187	0.000309353	0.000410072	0.000467626	0.000482014	0.000539568	0.000640288	0.000841727];
Curve3(2,:) = [-0.000309353	-0.000194245	-3.60E-05	7.91E-05	0.000165468	0.000280576	0.000366906	0.000496403	0.000654676];
Curve3(3,:) = [-0.00071223	-0.00052518	-0.000338129	-0.000179856	-5.04E-05	5.04E-05	0.000136691	0.000266187	0.000395683];
Curve3(4,:) = [-0.000985612	-0.000683453	-0.000395683	-0.000266187	-0.000122302	-3.60E-05	-7.19E-06	6.47E-05	6.47E-05];
Curve3(5,:) = [-0.00121583	-0.000841727	-0.000482014	-0.000309353	-0.00023741	-0.000223022	-0.000309353	-0.00042446	-0.000553957];

% Interpolate for given taper 
Curve(3,:) = interp1(ReferenceTaperRatio,Curve3,Taper,'linear','extrap');

%% Get SFDCY
% Interpolate to get one curve for given flapspan over wingspan
SFDCYcurve = interp1(ReferenceParameter,Curve,Parameter,'linear','extrap');

% Interpolate SFCDYcurve for given AR
xAxis2 = [3;4;5;6;7;8;9;10;11];
SFDCY = interp1(xAxis2,SFDCYcurve,AR,'linear','extrap');


end
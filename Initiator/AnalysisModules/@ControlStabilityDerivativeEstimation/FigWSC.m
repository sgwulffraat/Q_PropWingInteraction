% Digitized Roskam Figure 10.20 
% Wing sweep contribution to rolling moment due to sideslip

function [WSC] = FigWSC(~,WingPart)

Taper = WingPart.Tapers;                                              
ReferenceTaperRatio = [0;0.5;1.0];
AR = WingPart.AR;
SweepAngle = WingPart.SweepMid;
xAxis = -20:10:60 ;

%% Taper Ratio = 1
ReferenceAspectRatio1 = [1;2;4;6;8];
% Get data from curves
CorrelationCurve1(1,:) = [0.000959752 0.000365325 0 -0.000495356 -0.000959752 -0.00164087 -0.00229102 -0.00303406 -0.00377709];
CorrelationCurve1(2,:) = [0.0013 0.00056966 0 -0.00071207 -0.0014 -0.0023 -0.0030 -0.0043 -0.0061];
CorrelationCurve1(3,:) = [0.0015 0.00067 0 -0.000812 -0.0016 -0.00265 -0.0036 -0.0052 -0.0075];
CorrelationCurve1(4,:) = [0.0016 0.00072 0 -0.000862 -0.0017 -0.0028 -0.00395 -0.0057 -0.0087];
CorrelationCurve1(5,:) = [0.00173375 0.000773994 0 -0.000928793 -0.00188854 -0.00303406 -0.00430341 -0.00622291 -0.00990712];

% Interpolate for required AR
CorrelationCurve1 = interp1(ReferenceAspectRatio1,CorrelationCurve1,AR,'spline','extrap');

% Interpolate for given sweep
WSC(1,:) = interp1(xAxis,CorrelationCurve1,SweepAngle);


%% Taper Ratio = 0.5 
ReferenceAspectRatio2 = [1;2;8];
% Get data from curves
CorrelationCurve2(1,:) = [0.00109585 0.00049282 0 -0.000587927 -0.0011601 -0.00185631 -0.00255252 -0.0034052 -0.00435107];
CorrelationCurve2(2,:) = [0.00129 0.00065 0 -0.000587927 -0.0012601 -0.0021 -0.00351934 -0.0045 -0.0065];
CorrelationCurve2(3,:) = [0.00162569 0.000742476 0 -0.000836947 -0.00175228 -0.00272931 -0.00398717 -0.00574243 -0.00880798];

% Interpolate for required AR
CorrelationCurve2 = interp1(ReferenceAspectRatio2,CorrelationCurve2,AR,'spline','extrap');

% Interpolate for given sweep
WSC(2,:) = interp1(xAxis,CorrelationCurve2,SweepAngle);


%% Taper Ratio = 1 
ReferenceAspectRatio3 = [1;6;7;8];
% Get data from curves
CorrelationCurve3(1,:) = [0.00118961 0.000503896 0 -0.000711688 -0.00136623 -0.00198961 -0.00273766 -0.00361039 -0.00445195];
CorrelationCurve3(2,:) = [0.00153247 0.000597403 0 -0.000867532 -0.00167792 -0.00251948 -0.00354805 -0.00501299 -0.00738182];
CorrelationCurve3(3,:) = [0.00153247 0.000597403 0 -0.000867532 -0.00167792 -0.00251948 -0.00354805 -0.00501299 -0.00738182];
CorrelationCurve3(4,:) = [0.00153247 0.000597403 0 -0.000867532 -0.00167792 -0.00251948 -0.00354805 -0.00501299 -0.00738182];

% Interpolate for required AR
CorrelationCurve3 = interp1(ReferenceAspectRatio3,CorrelationCurve3,AR,'spline','extrap');

% Interpolate for given sweep
WSC(3,:) = interp1(xAxis,CorrelationCurve3,SweepAngle);


%% Final 
WSC = interp1(ReferenceTaperRatio,WSC,Taper,'linear') ;


end
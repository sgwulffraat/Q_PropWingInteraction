% Digitized Roskam Figure 10.22
% Fuselage correction factor 

function [Kf] = FigKf(~,WingPart)

% Get data and calculate parameter
AR = WingPart.AR;
Sweep = WingPart.SweepMid;
Span = WingPart.Span;
parameter = AR/cosd(Sweep);                                                

% Set up data
ReferenceParameter = [4.0;4.5;5.0;5.5;6.0;7.0;8.0];
CorrelationCurve(1,:) = [0.995833 0.995833 0.995833 0.995833 0.995833 0.995833 0.995833 0.986458 0.96875];
CorrelationCurve(2,:) = [0.994505 0.994505 0.99375 0.99375 0.99375 0.99375 0.975 0.946875 0.909375];
CorrelationCurve(3,:) = [0.994505 0.993305 0.992708 0.992708 0.992708 0.967708 0.928125 0.882292 0.828125];
CorrelationCurve(4,:) = [0.9905 0.9880 0.9875 0.9875 0.958333 0.91875 0.864583 0.808333 0.74375];
CorrelationCurve(5,:) = [0.993208 0.992719 0.992708 0.966667 0.929167 0.880208 0.823958 0.7625 0.695833];
CorrelationCurve(6,:) = [0.993208 0.992708 0.973958 0.940625 0.89375 0.841667 0.777083 0.709375 0.642708];
CorrelationCurve(7,:) = [0.991667 0.979167 0.955208 0.916667 0.865625 0.807292 0.741667 0.667708 0.59375];  

% Interpolate for given parameter
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,parameter,'spline','extrap');

% Interpolate for required lf/b
lf = WingPart.Position(1)+Span*tand(WingPart.SweepLE)+WingPart.Chords(end)/2 ;
x = lf/Span;
xAxis = 0:0.2:1.6 ; 
Kf = interp1(xAxis,CorrelationCurve,x,'spline','extrap') ;
end
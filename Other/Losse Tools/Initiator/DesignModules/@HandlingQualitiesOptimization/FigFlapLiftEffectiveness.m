% Digitized Roskam Figure 8.14 
% Lift Effectiveness of Plain Flap 

function [CLdelta_theory] = FigFlapLiftEffectiveness(obj,WingTcRatios,AircraftData,HT)
% Wing = obj.Aircraft.findPart('MainWing');
% [MAC, ~] = Wing.meanAeroChord;
tcRatio = mean(WingTcRatios);                                                   % Take the mean t/c ratio for entire wing

% Set-up curves for interpolation
ReferencetcRatio = [0;0.15];
Curve(1,:) = [1.8 2.5 3 3.49 3.8 4.15 4.45 4.65 4.9 5.15] ;
Curve(2,:) = [1.8 2.6 3.25 3.75 4.2 4.6 5 5.3 5.65 6.95] ;

% Interpolate for given tcRatio
NewCurve = interp1(ReferencetcRatio,Curve,tcRatio,'linear','extrap');

% Interpolate for given chord ratio
CFC = AircraftData.Elevator.MeanChord/HT.MAC;
CFCAxis = [0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5] ;
CLdelta_theory = interp1(CFCAxis,NewCurve,CFC,'spline','extrap');
end
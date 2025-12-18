function DorsalFin = VTdorsal(obj,Tail)
% Redefine the dorsal fin with the current tail planform.

DorsalFin = obj.Aircraft.findPart('DorsalFin');
Fuselage = obj.Aircraft.findPart('Fuselage');
sweepDorsal = obj.Controller.getSetting('DorsalFinLESweep');
RF = obj.Controller.getSetting('DorsalFinRootLengthFraction');

% Redefine basic properties
DorsalFin.SweepLE = sweepDorsal;
DorsalFin.RootChord = RF*Tail.RootChord;

% Get fuselage top line and vertical tail leading edge line
CA = Fuselage.CenterAirfoil;
LEtip = Tail.Outline(4,:);
LEroot = Tail.Outline(5,:);
xLine = [LEtip(1),LEroot(1)];
zLine = [LEtip(2),LEroot(2)];

% Intersection of the 2 lines is defined as dorsal fin position
[xIntersect,zIntersect] = polyxpoly(CA(:,1),CA(:,2),xLine,zLine);
DorsalFin.Position(1) = xIntersect;
DorsalFin.Position(3) = zIntersect;

% Forward tip point is repositioned with the scaling root of the tail
xForwardTip = -Tail.RootChord*RF;
zForwardTip = interp1(CA(:,1),CA(:,2),xIntersect-Tail.RootChord*RF) - zIntersect;
DorsalFin.ForwardTip = [xForwardTip,0,zForwardTip];

% Backward tip point is drawn from forward tip at constant sweep angle
xLEdorsal = [0, cosd(sweepDorsal)*100] + xForwardTip;
zLEdorsal = [0, sind(sweepDorsal)*100] + zForwardTip;
[xBackwardTip,zBackwardTip] = polyxpoly(xLEdorsal,zLEdorsal,xLine-xIntersect,zLine-zIntersect);
DorsalFin.BackwardTip = [xBackwardTip,0,zBackwardTip];


end
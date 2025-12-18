function [NoseShape] = getNoseWidth(obj,NSL,dEnd,NB,TaperAngle,uGridSize)
% The nose shape is used to scale the tapering of the cabin but will NOT be
% used within the fuselage generate.m function to produce the real
% geometry. A fourth order B-spline is created to guarantee tangency
% conditions at the center section and a blunt nose.

% Bezier spline (4 control points) [tip; cp1; cp2; NSL]
% Taper angle (positive: nose tapering to the front)

cp2x = NSL/2;
cp1w = NB * dEnd;
cp2w = dEnd-tan(TaperAngle)*(NSL-cp2x);
cPoints = [NSL 0; NSL cp1w; cp2x cp2w; 0 dEnd];
bPoints = bernsteinMatrix(length(cPoints)-1,linspace(0,1,uGridSize));
bezierCurve = bPoints*cPoints;
x0Nose = NSL - bezierCurve(:,1); % Reverse to align with global frame
d = bezierCurve(:,2);
if any(d<0)
    obj.showMessage('Width definition of fuselage nose has negative elements!')
end
NoseShape = [x0Nose, d];

end
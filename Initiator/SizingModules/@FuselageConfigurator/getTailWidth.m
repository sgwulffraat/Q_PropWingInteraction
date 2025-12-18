function [TailShape,BTA] = getTailWidth(obj,TSL,dStart,AftRatioWidth,BTA,TaperAngle,FL,uGridSize)
% The width shape will be used to obtain the required boat tail angle using
% a third order B-spline.
% The aft tapering of the cabin uses the width shape if there is a
% section within the tail. In that case, the width shape will NOT be used
% within fuselage generate.m to generate the real outer geometry.

% Boat Tail Angle
BTA = BTA/2; % Use half of the total boat tail angle
minBTA = atan((1-AftRatioWidth/2)*dStart / TSL);

% There are some cases in which the combination of TaperAngle and Boat Tail Angle 
% will not be feasible for a 3rd order B-spline. The lines which guarantee tagency
% might not cross and not produce a third point. The two cases are checked below:
% Check 1: BTA too low, fuselage taper too low
if TaperAngle <= atan(dStart/TSL) && minBTA >= BTA
    BTA = minBTA*1.2;
    obj.showMessage(['Fuselage boat tail angle increased to ' num2str(rad2deg(2*BTA)) ' degrees.'])
end
% Check 2: BTA too high, fuselage taper too high
if TaperAngle >= atan(dStart/TSL) && minBTA <= BTA
    BTA = minBTA*0.75;
    obj.showMessage(['Fuselage boat tail angle decreased to ' num2str(rad2deg(2*BTA)) ' degrees.'])
end

% Bezier spline (3 control points) [TSL; cp2; tip]
cp2x = ((1-AftRatioWidth/2)*dStart-tan(BTA)*TSL)/(tan(TaperAngle)-tan(BTA));
cp2w = dStart-tan(TaperAngle)*cp2x;
cPointsUpper = [0 dStart; cp2x cp2w; TSL AftRatioWidth*dStart];
bPoints = bernsteinMatrix(length(cPointsUpper)-1,linspace(0,1,uGridSize));
bezierCurve = bPoints*cPointsUpper;
x0Tail = bezierCurve(:,1) + FL-TSL;
d = bezierCurve(:,2);
TailShape = [x0Tail, d];

% Revert BTA to true value
BTA = BTA*2;

end
function [chord,X,Y,Z] = meanAeroChord(obj)
%MEANAEROCHORD Calculates the length of the M.A.C.

% Get chord of front- and rear wing
[frontMAC,frontX,frontY,frontZ] = obj.FrontWing.meanAeroChord;
[rearMAC,rearX,rearY,rearZ] = obj.RearWing.meanAeroChord;

% Calculate MAC with the weighted mean of front and rearwing
frontPlanform = obj.FrontWing.planform;
rearPlanform = obj.RearWing.planform;

chord = (frontMAC*frontPlanform + rearMAC*rearPlanform) / ...
    (frontPlanform + rearPlanform);
X = (frontX*frontPlanform + rearX*rearPlanform) / ...
    (frontPlanform + rearPlanform);
Y = (frontY*frontPlanform + rearY*rearPlanform) / ...
    (frontPlanform + rearPlanform);
Z = (frontZ*frontPlanform + rearZ*rearPlanform) / ...
    (frontPlanform + rearPlanform);

% Mirror if needed (after correct placement)
if obj.Mirror
    Y = -Y;
end

end


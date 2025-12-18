% Function determining the steady state coefficients for which the
% derivatives are estimated
% (D. Decloedt)

function [SS] = getSteadyState(obj,aero)
% Lift coefficient
SS.CL1 = aero.CL1;

% Drag coefficient
DragRes = obj.Controller.getModuleResults('DragModule');
coeff = polyfit(DragRes.CL,DragRes.CDclean,2);
SS.CD1 = polyval(coeff,SS.CL1);

% Thrust coefficient
SS.CTx1 = SS.CD1;

%% Remain to be implemented
% -Pitching moment coefficient
% -Pitching moment coefficient due to thrust

% Pitching Moment ch8.2.5
% SS.CM = cm0+dcmDcl*SS.CL1

end
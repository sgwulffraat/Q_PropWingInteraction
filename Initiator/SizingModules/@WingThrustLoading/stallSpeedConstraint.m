function [WingLoading, varargout] = stallSpeedConstraint(obj,StallSpeed,CLmax)
% Calculates the allowed wingloading for a given stall speed constraint.
% Input is a combination of stallspeed and max. lift coefficient. 

rho = obj.InputData.TakeOffATM.Density;

WingLoading = 0.5 * rho * StallSpeed^2 * CLmax;

if nargout == 2
   varargout{1} = ['V_{s} = ' num2str(StallSpeed) ' m/s @ C{L_{max}} = ' num2str(CLmax)];
end

end
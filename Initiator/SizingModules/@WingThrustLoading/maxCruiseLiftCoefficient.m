function [WingLoading, varargout] = maxCruiseLiftCoefficient(obj)
% Function to find Wing Loading limit during cruise conditions, based on
% the maximum lift coefficient at which buffet starts occurring. 
% Taken into account is the certification requirement that in a steady turn
% a load factor of n = 1.3 can be reached without buffeting.

n    = 1.3;                                             % Load factor
Mach = obj.Aircraft.Requirements.CruiseMach;            % Mach number during cruise
V    = obj.InputData.CruiseATM.SpeedOfSound * Mach;     % Cruise Speed
rho  = obj.InputData.CruiseATM.Density;                 % Density at cruise altitude
CruiseReqMTOM = obj.InputData.CruiseReqMTOM;            % Fraction of MTOM at which this requirement should be met

% MTOM       = obj.WeightResults.HarmonicMission.MTOM;
% CruiseMass = obj.Controller.getSetting('FFClimb') * MTOM;   % Mass at beginning of cruise 

CL_limit = buffetOnsetBoundary(Mach);
    
WingLoadingCruise = CL_limit * 0.5 * rho * V^2 / n;
% WingLoading = WingLoadingCruise * MTOM / CruiseMass;

WingLoading = WingLoadingCruise / CruiseReqMTOM;

if nargout == 2
    varargout{1} = ['n = ' num2str(n) ' during cruise, no buffet'];
end

end
function [J] = getAdvanceRatio(FanDiameter, RPM, Airspeed)
%% Function Description
% This function computes the advance ratio of the propeller. 

% -- Inputs --
% Airspeed      [m/s]
% RPM           [1/min]
% FanDiameter   [m]

%% Advance Ratio [-]
J = Airspeed/(RPM/60*FanDiameter);

end


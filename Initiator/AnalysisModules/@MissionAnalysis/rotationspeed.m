function [VR,V2] = rotationspeed(obj,Inputs)
% This function calculates the VR and V2 speeds for a given takeoff mass

% % Inputs:
% Inputs = Includes loaded data of other modules
% TOM = Takeoff Mass [kg]

ATM = Atmosphere(0);

CLmaxTO = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
% polar = Inputs.aeroResults.Polar.trimmed;
V_st_TO = sqrt(2*Inputs.TOM*ATM.Gravity/(ATM.Density*obj.Aircraft.Reference.Area*CLmaxTO));   % Take-off stall speed

% Initial state to run take-off
S.count(1) = 1;
S.t(1) = 0;
S.V(1) = 0;
S.h(1) = 0;
S.R(1) = 0;
S.W(1) = Inputs.TOM*ATM.Gravity;
S.Wfb(1) = 0;
S.gamma(1) = 0;
S.theta(1) = 0;
% S.polar = polar;
S.CO2eqCO2(1) = 0; 
S.CO2eqH2O(1) = 0; 
S.CO2eqNOx(1) = 0;
S.fakefuel(1) = 0;

% Minimum safety rotation speed rotation speed >= 1.05 minimum control speed. The minimum control speed is not known so 1.1 * stall speed is taken to have a safe margin. 
VR = 1.1*V_st_TO;

% Determination of V2, Continued take-off with one engine inoperative and engine failure after VR
Abort = 1; % Continued take-off with one engine inoperative and engine failure after VR

switch Inputs.engineType
    case 'TurboFan'
        [R,~] = takeoff(obj,Inputs,S,VR,VR+0.1,Abort); 
    case {'TurboProp', 'DuctedFan'}
        [R,~] = takeoffprop(obj,Inputs,S,VR,VR+0.1,Abort);
end
V2 = R.V(end);

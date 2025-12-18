function [MaxMotorPower, MotorPower] = getMotorPower(obj, Altitude, Airspeed, PowerSetting, Method)
%% Function Description
% This function is used to determine output power of a motor or gasturbine,
% based on the free stream conditions. 

% NOTE that this power is NOT the propulsive power, since this does not
% take into account any other propuslive efficiencies, such as propeller
% efficiency.

%% Input

% Determine TakeOff power fort ONE engine [W]
TOpower = obj.Aircraft.Parts.Engine1.Power;

%% Determine Power Factor [-]

switch Method
    
    case 'Ruijgrok'
        % Page 111 equation 8
        Density     = Atmosphere(Altitude).Density;
        Density0    = Atmosphere(0).Density;
        n           = 0.2;
        PowerFactor = (Density/Density0)^n;
        
    case 'LookUpTable'
        % NOTE that it is not known for which engine this look up table is
        % valid...
        [PowerFactor] = PMaxProp(Airspeed,Altitude);

end

%% Determine Motor Power [W]
MaxMotorPower   = PowerFactor * TOpower;
if ~isempty(PowerSetting)
    MotorPower  = MaxMotorPower * PowerSetting;
else
    MotorPower  = [];
end
        

end


function [Re] = getRe(Altitude,Airspeed,Chord)
%% Function Description
% This function is used to define the Reynolds number based on a given
% altitude, Veff, and propeller local chord. 

% -- Inputs -- 
% Altitude  [m]
% Airspeed  [m/s]
% Chord     [m]

% Nick van den Dungen (2016)

%% Atmospheric conditions
[Temp0 a0 Ps0 rho0] = atmosisa(0);          % Atmospheric properties at sea level
[Temp a Ps rho]     = atmosisa(Altitude);   % Atmospheric properties  

%% Dynamic viscosity
mu0 = 1.7894e-5;    % dynamic viscosity at sea level [kg/m*s]
mu  = mu0 * ((Temp/Temp0)^1.5) * ((Temp0+110)/(Temp+110)); % Sutherland formula for dynamic viscosity
%% Reynolds number
Re = rho*Airspeed*Chord/mu;    % Reynolds number

end % End of function


function [CF] = function_CF(rho,V,Mu,x_cr,c)

% function_CF.m
% Calculates the friction coefficient
%
% Laminar and turbulent friction coeffients, critical distance based on
% Fundamentals of Aerodynamics by John D. Anderson 
%
% 17 January 2006
% Version 1.0
% By Sam Walbers

Re = rho*V*c/Mu;          % Reynolds number   [-]

CF_lam  = 1.328/(Re^0.5); % Laminar friction coefficient
CF_turb = 0.074/(Re^0.2); % Turbulent friction coefficient 

if c < x_cr;
    CF_norm = CF_lam;
else
    CF_norm = (x_cr*CF_lam + (c-x_cr)* CF_turb)/c;
end

% Equivalent sand grain roughness
k_sg  = 0.001*0.0254;     % Equivalent sand grain roughness [m]
Re_sg = (39.5*c/k_sg)^(1/0.94);
CF_sg = 0.074/(Re_sg^0.2);   % Turbulent friction coefficient

if CF_norm > CF_sg;
    CF = CF_norm;
else
    CF = CF_sg;
end
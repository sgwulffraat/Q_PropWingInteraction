function [CF] = skinFriction(c,Re,ReTr,Mach)
% Calculates the friction coefficient of a flat plate of length 'c' at
% Reynolds number 'Re'. Transition occurs at Reynolds number 'ReTr' 
%
% Laminar and turbulent friction coeffients, critical distance based on
% Fundamentals of Aerodynamics by John D. Anderson 
%
% 17 January 2006
% Version 1.0
% By Sam Walbers
% Modified by JYB, 2016

if nargin == 3
    Mach = 0;
end

% Empirical friction coefficients
CF_lam  = 1.328/(Re^0.5);               % Laminar
CF_turb = RoskamVIfigure43(Mach,Re);    % Turbulent
% CF_turb = 0.074/(Re^0.2);             % Simple turbulent

% Equivalent sand grain roughness
k_sg  = 0.001*0.0254;                   % Equivalent sand grain roughness [m]
Re_sg = (39.5*c/k_sg)^(1/0.94);
CF_sg = 0.074/(Re_sg^0.2);              % Turbulent friction coefficient

% Pick heighest Coefficient between Roskam fit and ESG
CF_turb = max(CF_turb,CF_sg);

% Calculate friction coefficient, scaled with ReTr
if ReTr > Re
    CF = CF_lam;
else
    CF = (ReTr*CF_lam + (Re-ReTr)* CF_turb)/Re;
end

end
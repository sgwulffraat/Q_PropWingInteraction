function [CO2eqCO2,CO2eqH2O,CO2eqNOx] = efficiency(Wfb,altitude)
% This function calculates the CO2 equivalent emissions 
% Source: Reduced environmental impact by lowered cruise altitude for liquid hydrogen-fuelled aircraft, Svensson et. al. 

% % Inputs:
% Wfb = Amount of fuel burned [kg]
% altitude = flight altitude [m]

% For Kerosene, kg/kg fuel
CO2_kg = 3.160; 
H2O_kg = 1.240;
NOx_kg = 0.014; 

% Absolute emissions
CO2 = CO2_kg*Wfb;
H2O = H2O_kg*Wfb;
NOx = NOx_kg*Wfb;

% GWP relations
fGWPH2O = [0 0 0 0 0 0 0 0 0 0 0.24 0.34 0.43 0.53 0.62 0.72 0.82];
fGWPNOx = [-7.1 -7.1 -7.1 -4.3 -1.5 6.5 14.5 37.5 60.5 64.7 68.9 57.7 46.5 25.6 4.6 0.6 0.6];

h = altitude/1000;
hl = floor(real(h));
if hl < 0 % Prevents errors at end of landing 
    hl = 0;
end
hu = ceil(real(h));
if hu < 0 % Prevents errors at end of landing 
    hu = 0;
end

% disp(hu);
% disp(hl);

% Calculate CO2 equivalent emissions per kg
GWPH2O = fGWPH2O(hl+1)+(fGWPH2O(hu+1)-fGWPH2O(hl+1))*(h-hl);
GWPNOx = fGWPNOx(hl+1)+(fGWPNOx(hu+1)-fGWPNOx(hl+1))*(h-hl);
% GWPH2O = 0.1;
% GWPNOx = 0.1;

% Calculate total CO2 equivalent emissions
CO2eqCO2 = CO2;
CO2eqH2O = H2O*GWPH2O;
CO2eqNOx = NOx*GWPNOx;

end
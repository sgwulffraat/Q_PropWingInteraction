function [CNa, ts_a] = PropNormalForce(obj,incase)
% Calculates propeller normal force derivative based on the model by De Young
% Adopted from the equations presented by Alba, Elham, Veldhuis en German
% AIAA 2017-4329 / DOI 10.2514/6.2017-4329

%% Preliminaries - processing of parts and settings
% Engine data
Engines     = obj.Aircraft.findPart('Engine',true);
nonElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Turbine')),Engines));

rpm   = nonElectEngines{1}.Fan.RPM;

% Taking data from engine 1 - assuming all engines have equal propeller geometry
prop = nonElectEngines{1}.Fan;

% Propeller geometry saves to temporary variables
B    = prop.NoBlades;
D    = prop.Diameter;

%% Thrust and atmospheric condition from input
T    = incase.T;
rho  = incase.Atm.Density;

%% ASSUMPTIONS - best to be replaced with actual propeller data
% Chords taken from front-view image of Hamilton Standard 586F
% Very inaccurate - should be replaced with actual data
c_25 = 0.35;
c_50 = 0.28;
c_75 = 0.24;
c_95 = 0.10;
% Average chord calculation (Thijs Bouquet)
c_av = 0.16*(0.5*c_25 + 2*c_50 + 2*c_75 + c_95);
% TO BE REPLACED WITH:      getChords(obj.Aircraft.Parts.Engine1.Fan.Blade)
CLa_c_av = 1/(2*pi);

% Zero-lift blade angle at 0.75R 
Beta_0 = 25;

%% Calculations of propeller performance parameters
% Rotations per second
n   = rpm/60;
% Propeller advance ratio
J   =   incase.Vinf/(n*D);
% Thrust coefficient (note, different definition than before!)
Tc  =   (8 / (pi*J^2)) * (T / (rho*n^2*D^4));
% Empirical factor based on wind-tunnel experiments
f   =   1 + 0.5*(sqrt(1+Tc)-1) + (Tc / (4*(2+Tc)));
% Effective propeller solidity
sigma_e = 4/3 * (B/pi) * (c_av/D) * ((CLa_c_av)/(0.95*2*pi));
% Normal coefficient gradient
CNa     = ((4.25*sigma_e) / (1 + 2*sigma_e)) * sind(Beta_0 + 3) * f * (pi*J^2)/8;

%% Deflection of slipstream due to normal force
% The factor f reduces to f = 1 + 0.5*(1-1) + 0/8, ergo f = 1
f = 1;
% All other values are independent on the thrust
CNa_Tc0 = ((4.25*sigma_e) / (1 + 2*sigma_e)) * sind(Beta_0 + 3) * f * (pi*J^2)/8;
% dTHeta_s / dalpha_p
ts_a = CNa_Tc0 * ((1 + Tc - sqrt(1+Tc))/(2 + Tc)) * ((3 + 2*Tc + sqrt(1+Tc))/((2+Tc)^2)) * (sqrt(1+Tc)/4) * 8/(pi*J^2);
end

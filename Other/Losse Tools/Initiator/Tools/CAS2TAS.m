function TAS = CAS2TAS(CAS,h)
% This function converters a given Calibrated Air Speed to corresponding True Air Speed at the given altitude.

% % Inputs:
% CAS = Calibrated Air Speed [m/s]
% h = altitude [m]

[~,a0,P0,~] = atmosisa(0);
[~,a,P,~] = atmosisa(h);

qc = P0*((1+0.2*(CAS/a0)^2)^(7/2)-1);
[TAS] = a*sqrt(5*((qc/P+1)^(2/7)-1));


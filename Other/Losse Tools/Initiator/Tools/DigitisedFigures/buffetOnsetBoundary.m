function CL = buffetOnsetBoundary(Mach)
% Returns the critical value of CL at a specified Mach number, at which
% buffet is expected to occur.
% 
% Note that this is a very rough method, based on data from existing
% aircraft (source: Obert). If another method is available to estimate the 
% critical lift coefficients, it should be used.
% 
% Written by Arne Slingerland (11-2013)

% Data points
% M  = [0.2 0.3 0.4 0.5 0.6 0.7 0.75 0.8 0.85 0.9 0.92 0.93 0.935 0.94];
% CL_crit = [1.3 1.2 1.1 1.0 0.9 0.85 0.85 0.8 0.72 0.6 0.5 0.4 0.3 0.2];
% M = [0.2 0.6 0.7 0.75 0.8 0.85 0.9 0.92 0.93 0.935 0.94];
% CL_crit = [1.35 0.97 0.92 0.87 0.82 0.75 0.6 0.5 0.4 0.3 0.2];

M = [0.2 0.6 0.7 0.75 0.8 0.85 0.9 0.925 0.95 0.965 0.975];
CL_crit = [1.45 0.97 0.92 0.87 0.82 0.75 0.6 0.5 0.4 0.3 0.2];

CL = interp1(M,CL_crit,Mach);

end
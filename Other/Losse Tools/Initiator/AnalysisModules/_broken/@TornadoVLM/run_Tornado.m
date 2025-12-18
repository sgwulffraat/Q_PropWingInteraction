function [results,ref,lattice] = run_Tornado(geo,wake,Alt,Mach,alpha,beta,P,Q,R,CC,ref_point)
% Tornado analysis routine



% Write reference point to geo. structure
geo.ref_point       = ref_point;

% Retrieving flight state variables
state               = TornadoVLM.torn_State(Alt,Mach,CC,alpha,beta,P,Q,R);

% Generate a lattice in Tornado
[lattice,ref]       = fLattice_setup2(geo,state,wake);

results.dwcond      = 0;

% Tornado solver
[results,lattice]   = solver9(results,state,geo,lattice,ref,wake);

% Tornado coefficients output
results             = coeff_create2(results,lattice,state,ref,geo);

% Induced drag calculation
results             = trefftz5(results,state,geo,lattice,ref,0);


end
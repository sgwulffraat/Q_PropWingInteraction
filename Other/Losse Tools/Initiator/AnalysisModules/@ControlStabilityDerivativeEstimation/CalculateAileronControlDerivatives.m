function [AileronDerivatives] = CalculateAileronControlDerivatives(obj,imp,aero)

% HARDCODED:
Diff = 0.9;                                                                 % Aileron Differential

% Call MainWing and elevator
EqWing = imp.EqWing;
Aileron = imp.Aileron;

% Aileron deflection
da_left = Aileron.Deflection;                         
da_right = Diff*da_left;
da = (da_left+da_right)/2;                                                  % Eqn 10.112

%% side-force-due-to-aileron derivative
AileronDerivatives.Cy_aileron = 0 ;                                         % Negligible for most conventional aileron arrangements

%% rolling-moment-due-to-aileron derivative
% Determine the rolling effectiveness for full chord ailerons
RollMomParameter = FigRollMomPar(obj,imp,aero);                             % Fig 10.46
Cl_deltafc = aero.k_Wing/aero.Beta*RollMomParameter ;                       % Eqn 10.107

% Determine the rolling effectiveness for partial chord ailerons
kfactor = FigKFactor(obj,EqWing,Aileron);                                   % Fig 8.13
cldelta_theory = FigFlapLiftEffectiveness(obj,EqWing,Aileron);              % Fig 8.14
cldelta_fraction = FigLiftCorrection(obj,EqWing,Aileron,aero);              % Fig 8.15
cl_delta = cldelta_fraction*cldelta_theory*kfactor ;                        % Eqn 10.110
cl_alpha_a = aero.CL_alpha_wing ;                                           % Assumption: aileron CL_alpha is the same as the Main Wing's
alfa_delta_a = cl_delta/cl_alpha_a ;                                        % Eqn 10.109
Cl_delta =alfa_delta_a*Cl_deltafc;                                          % Eqn 10.108

% Effect of differential deflection
Cl_a = (Cl_delta/2)*da_left + (Cl_delta/2)*da_right;                        % Eqn 10.11

% Aileron roll control power derivative
Cl_aileron = Cl_a/da;                                                       % Eqn 10.13
AileronDerivatives.Cl_aileron = Cl_aileron;                                 % Store Result

%% yawing-moment-due-to-aileron derivative
Ka = FigCorrelationKa(obj,imp);                                             % Fig 10.48 
AileronDerivatives.Cn_aileron = Ka*aero.CL_wing*Cl_aileron;                 % Eqn 10.114

%% Save the results in a seperate m.file
save('AileronDerivatives.mat','AileronDerivatives') ;
end
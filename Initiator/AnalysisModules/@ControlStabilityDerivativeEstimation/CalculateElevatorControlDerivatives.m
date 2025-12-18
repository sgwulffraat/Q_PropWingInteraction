function [ElevatorDerivatives] = CalculateElevatorControlDerivatives(obj,imp,aero)

% Call aircraft parts
HTail = imp.HTail;
Elevator = imp.Elevator;
EqWing = imp.EqWing;

%% The drag-due-to-elevator derivative CD_deltae
% Alpha due to elevator 
Kb = FigKb(obj,HTail,Elevator);                                             % Fig 8.52
k = FigKFactor(obj,HTail,Elevator) ;                                        % Fig 8.13
cl_delta_theory = FigFlapLiftEffectiveness(obj,HTail,Elevator);             % Fig 8.14
cl_delta_fraction = FigLiftCorrection(obj,HTail,Elevator,aero);             % Fig 8.15
ARCRE = FigARCRE(obj,HTail,Elevator);                                       % Fig 8.53                                                  
alpha_deltae = Kb*(cl_delta_fraction)*cl_delta_theory*k/...                 % Eqn 10.94
    aero.CL_alpha_ht*ARCRE ;        

% Lift due to stabilizer incidence derivative
CL_ih = imp.eta_ht*(HTail.Area/EqWing.Area)*aero.CL_alpha_ht;               % Eqn 10.91

% Drag-due-to-stabilizer-incidence derivative
CD_ih = 2*(aero.CL/(pi*EqWing.AR*imp.e))*aero.CL_alpha_ht*imp.eta_ht*...     % Eqn 10.89
 (HTail.Area/EqWing.Area);     

% Drag-due-to-elevator deravitive
ElevatorDerivatives.CDelevator = alpha_deltae*CD_ih;                     	% Eqn 10.93

%% The lift-due-to-elevator derivative
ElevatorDerivatives.CLelevator = alpha_deltae*CL_ih;                     	% Eqn 10.95

%% The pitching-moment-due-to-elevator derivative Cm_deltae
% pitching moment due to stabilizer incidence derivative
Cm_ih = -(aero.CL_alpha_ht)*imp.eta_ht*imp.Vhbar;                           % Eqn10.92
ElevatorDerivatives.Cm_elevator = alpha_deltae*Cm_ih;                       % Eqn10.96

%save('ElevatorDerivatives.mat','ElevatorDerivatives') ;
end
% CHECK! 
% The results produced by this module seem to be too large (D. Decloedt,
% 18/02/2016)


function [PRD] = CalculatePitchRateDerivatives(obj,imp,aero)
% Call MainWing
EqWing = imp.EqWing;
x_cg = imp.AircraftCG(1)-EqWing.MACLE(1) ;                                  % Fig 10.39

%% Drag-due-to-pitch-rate derivative CD_q
% negligible for almost all airplanes
PRD.CDq = 0 ; 

%% Lift-due-to-pitch-rate derivative CL_q
% Calculate the wing contribution
SweepQC = EqWing.SweepQC;
B = sqrt(1-(aero.Mach^2)*(cosd(SweepQC))^2) ;                               % Eqn 10.64

% Distance between aircraft c.g. and wing AC in x-direction 
xw = EqWing.AC(1)-imp.AircraftCG(1) ;                                       % Fig 10.39

% Average wing airfoil lift-curve-slope 
cl_alpha_w = aero.CL_alpha_wing ;                                           % The wing airfoil lift curve at the average chord may be used                                             
CL_q_wing_M0 = (0.5+2*xw/EqWing.MAC)*cl_alpha_w ;                           % Eqn 10.71

% Determine the wing contribution
CL_q_wing = ((EqWing.AR+2*cosd(SweepQC))/...                                % Eqn 10.70
    (EqWing.AR*B+2*cosd(SweepQC)))*CL_q_wing_M0 ; 

% Calculate the horizontal tail contribution 
if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    HTail = imp.HTail;
    x_ac_ht = HTail.AC(1)-EqWing.MACLE(1) ;                                 % Fig 10.39
    Vh_bar = imp.Vhbar ;                                                    % Eqn 10.23
    CL_q_ht = 2*aero.CL_alpha_ht*imp.eta_ht*Vh_bar ;
else
    CL_q_ht = 0; 
end

% Calculate the canard contribution
if ~isempty(obj.Aircraft.findPart('canard'))
    Canard = imp.Canard;
    x_ac_c = MainWing.MACLE(1)-Canard.AC(1) ;                               % Fig 10.39
    Vc_bar = imp.Vc;                                                        % Eqn 10.23
    CL_q_canard = -2*aero.CL_alpha_c*imp.eta_c*Vc_bar ;                     % Eqn 10.73
else
    CL_q_canard = 0 ;
end

% Calculate the resultant derivative
PRD.CLq = CL_q_wing+CL_q_ht+CL_q_canard ;                                   % Eqn 10.69

%% Pitching-moment-due-to-pitch-rate derivative
% Wing contribution parameters
xw = imp.xbar;                                                              % Call the distance AC to CG
cbar = EqWing.MAC ;                                                         % Call the MAC
xbar = xw/cbar;
Kw = obj.FigKw(EqWing);                                                     % Kw factor from Fig10.40
AR = EqWing.AR;

% Wing contribution at M=0  
Cm_q_wing_M0 = -Kw*aero.CL_alpha_wing*cosd(SweepQC)*...                     % Eqn 10.77
    ((AR*(2*xbar^2+0.5*xbar)/(AR+2*cosd(SweepQC)))+...
    (1/24)*(AR^3*(tand(SweepQC))^2)/(AR+6*cos(SweepQC))+1/8) ;

% Wing Contribution
Cm_q_wing = Cm_q_wing_M0*((AR^3*(tand(SweepQC))^2)/(AR*B+6*...              % Eqn 10.76
    cosd(SweepQC))+3/B)/((AR^3*(tand(SweepQC))^2)/(AR+6*cos(SweepQC))+3) ;

% Calculate the horizontal tail contribution
if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    Cm_q_ht = -2*aero.CL_alpha_ht*imp.eta_ht*Vh_bar*...
        (x_ac_ht/cbar-x_cg/cbar) ;
else
    Cm_q_ht = 0;
end

% Calculate the canard contribution
if ~isempty(obj.Aircraft.findPart('canard'))
    Cm_q_canard = -2*aero.CL_alpha_c*imp.eta_c*Vc_bar*...
        (x_ac_c/EqWing.MAC+x_cg/EqWing.MAC) ;
else
    Cm_q_canard = 0;
end

% Calculate the resultant derivative
PRD.Cmq = Cm_q_wing + Cm_q_ht +Cm_q_canard ;
end
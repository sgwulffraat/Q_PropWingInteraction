function [YRD] = CalculateYawRateDerivatives(obj,imp,aero,Cybeta_vt)

% Call the aircraft parts in imp
EqWing = imp.EqWing;
Flap = imp.Flap;
alpha = aero.alpha;

%% Side-force-due-to-yaw-rate derivative Cy_r
YRD.Cyr = -2*Cybeta_vt*(imp.lv*cosd(alpha)+imp.zv*sin(alpha))/EqWing.Span;   % eqn10.80 

%% Rolling-moment-due-to-yaw-rate derivative Cl_r
% the wing contribution
SweepQC = EqWing.SweepQC;                                                   % Take the average of the wing quarter sweep
B = sqrt(1-aero.Mach^2*(cosd(SweepQC))^2);                                  % Eqn 10.64
AR = EqWing.AR;                                                             % Call the wing's aspect ratio

% Lifting Effect
RMduetoY = FigWRML(obj,EqWing) ;                                            % Fig 10.41  [1/rad]

% Slope of the rolling moment due to roll rate at zero lift
Ratio1 = RMduetoY*(1+(AR*(1-B^2))/(2*B*(AR*B+2*cosd(SweepQC)))+...          % Eqn 10.83
    (AR*B+2*cosd(SweepQC))/(AR*B+4*cosd(SweepQC))*(tand(SweepQC))^2/8)/...
    (1+(AR+2*cosd(SweepQC))/(AR+4*cosd(SweepQC))*(tand(SweepQC))^2/8) ;

% Dihedral parameter
dp = 0.083*(pi*AR*sind(SweepQC))/(AR+4*cos(SweepQC)) ;                      % Eqn 10.84

% Increment in Cl_r due to twist 
WTE = FigWTE(obj,EqWing) ;                                                  % Fig 10.42

% effect of the symmetric flap deflection on the rolling moment due to roll rate
SFDCR = FigSFDCR(obj,EqWing,Flap);                                          % Fig 10.43

% delta cl (8.1.2.1)
Cldelta_theory = aero.Cldelta_theory ;                                      % Fig 8.14
Cldelta_fraction = aero.Cldelta_fraction ;                                  % Fig 8.15
kfactor = aero.kfactor ;                                                    % Fig 8.13
delta_f = Flap.Deflection;                                                  % Flap deflection [deg]

if~isnan (delta_f)
    deltacl = Cldelta_theory*Cldelta_fraction*degtorad(delta_f)*kfactor;        % Eqn 8.4; % Only valid for plain flaps!
    % alphaf
    cl_alpha = aero.CL_alpha_wing ;                                             % Airfoil lift curve slope (flaps-up)
    alpha_delf = deltacl/cl_alpha*delta_f ;                                     % Eqn 10.66 [-]
else
    delta_f = 0;
    alpha_delf = 0;
end

% Determine the wing Contribution
CL_wing = aero.CL_wing;                                                     % Call the wing lift coefficient
Dihedral = degtorad(EqWing.Dihedrals);                                      % Assume one dihedral [rad]
Cl_r_wing = CL_wing*Ratio1+dp*Dihedral+WTE*EqWing.Twist+...                 % Eqn 10.82 CHECK units
    SFDCR*alpha_delf*delta_f ; 

% the vertical tail contribution
Cl_r_vt = -(2/EqWing.Span^2)*(imp.lv*cosd(alpha)+imp.zv*sind(alpha))*...    % Eqn 10.85
    (imp.zv*cosd(alpha)-imp.lv*sind(alpha))*Cybeta_vt ;

% Calculate the resultant derivative
YRD.Clr = Cl_r_wing + Cl_r_vt ;                                             % Eqn 10.81

%% Yawing-moment-due-to-yaw-rate derivative Cn_r
% the wing contribution
% wing yaw damping derivative: lifting effect 
WYDDL = FigWYDDL(obj,imp);                                                  % Fig 10.44

% wing yaw damping derivative: drag effect 
WYDDD = FigWYDDD(obj,imp);                                                  % Fig 10.45

% zero-lift drag coefficient of the wing CD0_wing
Cn_r_wing = WYDDL*CL_wing^2+WYDDD*aero.CD0_wing ;                           % Eqn 10.87

% the vertical tail contribution
Cn_r_vt = (2/EqWing.Span^2)*(imp.lv*cosd(alpha)+...                         % Eqn 10.88
    imp.zv*sind(alpha))^2*Cybeta_vt ; 

% Calculate the resultant derivative
YRD.Cnr = Cn_r_wing + Cn_r_vt ;
end
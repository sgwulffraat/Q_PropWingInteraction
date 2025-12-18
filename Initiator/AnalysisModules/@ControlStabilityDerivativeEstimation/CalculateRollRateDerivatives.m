function [RRD,aero] = CalculateRollRateDerivatives(obj,imp,aero,Cybeta_vt)

% HARDCODED
alpha = aero.alpha;
CLratio = 1;                                                                % Assumption: the lift coefficient vs alpha curve is linear over the range Cl=o to CLcruise


% Call Fuselage, VTail and Mainwing
VTail = imp.VTail;
EqWing = imp.EqWing; 
Flap = imp.Flap;

%% Side-force-due-to-roll-rate derivative Cy_p
% Calculate Clp
k = aero.k_Wing;
Beta = aero.Beta;
RDP = FigRollDampPar(obj,EqWing,aero);                                      % Fig 10.35
Clp = (k/Beta)*RDP;

% Calculate Cy_p
z_qc = imp.zw + EqWing.Chords(1)/4*tand(EqWing.Twist(1));                   % Z-position of the wing root quarter chord point
z = abs(imp.AircraftCG(3)-z_qc);                                            % Distance z_qc to aircraft cg
RRD.Cyp = 2*Cybeta_vt*(imp.zv*cosd(alpha)-imp.lv*sind(alpha))/...           % Eqn 10.50
     EqWing.Span+3*sind(EqWing.Dihedrals)*(1-(4*z/EqWing.Span)*...
     sind(EqWing.Dihedrals))*Clp;



%% Rolling-moment-due-to-roll-rate derivative Cl_p
% Wing contribution 
% Dihedral effect
Dihedral = EqWing.Dihedrals;
DihedralEffect = 1-(4*imp.zw/EqWing.Span)*sind(Dihedral)+ ...               %eqn10.55
    12*(imp.zw/EqWing.Span)^2*(sind(Dihedral))^2; 

% drag-due-to-lift roll damping parameter (Fig10.36)
DLR = FigDLRollDampPar(obj,EqWing) ; 

% wing drag contribution 
CLwing = aero.CL_wing ;                                                     % Call the wing lift coefficient and 
CD0_wing = aero.CD0_wing;                                                   % Call the zero-lift drag coefficient 
DeltaClpDrag = DLR*CLwing^2-0.125*CD0_wing ;                                % Eqn 10.56

% Determine the wing contribution % Eqn 10.52
Cl_p_wing = RDP*k/aero.Beta*CLratio*DihedralEffect+DeltaClpDrag ; 

% Determine the horizontal tail contribution
if ~isempty(obj.Aircraft.findPart('horizontaltail'))
    % Set-up parameters for the HTail Rol Damping derivative
    HTail = imp.HTail;                                                      % Call the HTail
    RDPHT = FigRollDampPar(obj,HTail,aero);                                 % Fig 10.35
    kHT = aero.k_HTail ;                                                    % Call k_HTail
    DihedralEffectHT = 1-4*imp.zw/(HTail.Span*sind(HTail.Dihedrals))+ ...   % Eqn 10.55
        12*(imp.zw/HTail.Span)^2*(sind(HTail.Dihedrals))^2;
    DLRHT = FigDLRollDampPar(obj,HTail) ;                                   % Fig10.36
    CLHtail = aero.CL_HTail ;                                               % Call the HTail lift coefficient
    DeltaClpDragHT = DLRHT*CLHtail^2-0.125*CD0_wing ;                       % Eqn 10.56
    % Get the HTail Roll damping derivative
    HTRollDampDerivative = RDPHT*kHT/aero.Beta*CLratio*...                  % Eqn 10.52
        DihedralEffectHT+DeltaClpDragHT ;                      
    % Determine the HTail Contribution
    Cl_p_ht = 0.5*HTRollDampDerivative*(HTail.Area/EqWing.Area)*...
        (HTail.Span/EqWing.Span)^2 ;
else
    Cl_p_ht = 0;
end

% Determine the vertical tail contribution
Cl_p_vt = (2/imp.EqWing.Span^2)*abs((imp.zv*cosd(aero.alpha)-...             % Eqn 10.60
    imp.lv*cosd(aero.alpha))*(imp.zv*cosd(aero.alpha)-...
    imp.lv*sind(aero.alpha)-imp.zv))*Cybeta_vt;                           

% Calculate the resultant derivative 
RRD.Clp = Cl_p_wing + Cl_p_ht +Cl_p_vt ;

%% Yawing-moment-due-to-roll-rate derivative Cn_p
% Call variables
AR = EqWing.AR;
SweepQC = EqWing.SweepQC;
MAC = EqWing.MAC;

% the wing contribution                                                     
B = sqrt(1-aero.Mach^2*(cosd(SweepQC))^2) ;                                 % Eqn 10.64

% Eqn 10.63 and 10.65
CnpCL_00 = (-1/6)*(AR+6*(AR+cosd(SweepQC))*((imp.xbar/MAC)*...              % 1/rad
    (tand(SweepQC)/AR+(tand(SweepQC))^2/12)))/(AR+4*cosd(SweepQC)) ;   
CnpCL_0 = ((AR+4*cosd(SweepQC))/(AR*B+4*cosd(SweepQC)))*...
    ((AR*B+0.5*(AR*B+cos(SweepQC))*(tand(SweepQC))^2)/...
    (AR+0.5*(AR+cosd(SweepQC))*(tand(SweepQC))^2))*CnpCL_00 ;

% wing twist contribution 
WTCY = FigWTCY(obj,EqWing);                                                 % Fig10.37

% contribution due to symmetrical flap deflection
SFDCY = FigSFDCY(obj,EqWing,Flap) ;                                         % Fig10.38

% flap deflection employed
delta_f = degtorad(Flap.Deflection);                                        % [rad]

if ~isnan(delta_f)
    % delta cl (8.1.2.1)
    Cldelta_theory = FigFlapLiftEffectiveness(obj,EqWing,Flap) ;                % Fig 8.14
    aero.Cldelta_theory = Cldelta_theory;                                       % Store in aero
    Cldelta_fraction = FigLiftCorrection(obj,EqWing,Flap,aero) ;                % Fig 8.15
    aero.Cldelta_fraction = Cldelta_fraction;                                   % Store in aero
    kfactor = FigKFactor(obj,EqWing,Flap) ;                                     % Fig 8.13
    aero.kfactor = kfactor;                                                     % Store in aero
    deltacl = Cldelta_theory*Cldelta_fraction*delta_f*kfactor ;                 % Eqn 8.4

    % alpha_delf 
    cl_alpha = aero.CL_alpha_wing ;
    alpha_delf = deltacl/cl_alpha*delta_f ;                                     % Eqn 10.66

    
else
    alpha_delf = 0;
    delta_f = 0;
    aero.Cldelta_theory = 0;
    aero.Cldelta_fraction = 0;
    aero.kfactor = 0; 
end
% Determine the wing contribution 
Cn_p_wing = CnpCL_0*aero.CL_wing+WTCY*EqWing.Twist+SFDCY*alpha_delf*...     % Eqn 10.62
    delta_f;  

% Determine the vertical tail contribution
Cn_p_vt = -(2/EqWing.Span^2)*(imp.lv*cosd(alpha)+imp.zv*sind(alpha))*...    Eqn 10.67
    (imp.zv*cosd(alpha)-imp.lv*sind(alpha)-imp.zv)*Cybeta_vt ;

% Calculate the resultant derivative
RRD.Cnp = Cn_p_wing + Cn_p_vt ;
end
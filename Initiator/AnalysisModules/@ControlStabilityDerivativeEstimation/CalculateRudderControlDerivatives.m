function [RudderDerivatives] = CalculateRudderControlDerivatives(obj,imp,aero)

% Call aircraft parts in imp
VTail = imp.VTail;
Rudder = imp.Rudder;
MainWing = imp.MainWing;

%% Side-force-due-to-rudder derivative
% Correction factors
kprime = FigKFactor(obj,VTail,Rudder);                                      % Fig 8.13
Kb = FigKb(obj,VTail,Rudder) ;                                              % Fig 8.52
cl_delta_theory = FigFlapLiftEffectiveness(obj,VTail,Rudder);               % Fig 8.14
cl_delta_fraction = FigLiftCorrection(obj,VTail,Rudder,aero);               % Fig 8.15
ARCRE = FigARCRE(obj,VTail,Rudder);                                         % Fig 8.53

% Transform 3D CL VTail from deg to rad 
CL_alpha_vt = degtorad(aero.CL_alpha_vt);

Cy_rudder = (CL_alpha_vt/aero.DCLDA_VTail)*(kprime*Kb)*ARCRE* ...           % Eqn 10.123a
    cl_delta_fraction*cl_delta_theory*(VTail.Area/MainWing.Area)*...
    imp.eta_ht;

RudderDerivatives.Cyrudder = Cy_rudder;

%% Rolling-moment-due-to-rudder derivative
RudderDerivatives.Clrudder = ((imp.zv*cosd(aero.alpha)-...                  % Eqn 10.457
    imp.lv*sind(aero.alpha))/MainWing.Span)*Cy_rudder ;

%% Yawing-moment-due-to-rudder derivative
RudderDerivatives.Cnrudder = -Cy_rudder*(imp.lv*cosd(aero.alpha)+...
    imp.zv*sind(aero.alpha))/MainWing.Span;

%save('RudderDerivatives.mat','RudderDerivatives') ;
end
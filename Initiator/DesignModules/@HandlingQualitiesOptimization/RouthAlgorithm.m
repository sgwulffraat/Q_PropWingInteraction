function [RouthSP, Psp,omega_sp] = RouthAlgorithm(obj,LTI,Ac,Aero,Derivatives,LQR,CCD,AircraftData)
%% Computation of the characteristic polynomial from the A matrix
Psp.p0 = 1;
Psp.p1 = (-Ac(1,1)-Ac(2,2));
Psp.p2 = (Ac(1,1)*Ac(2,2)-Ac(1,2)*Ac(2,1));   
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                   Modified Routhian Algorithm                       %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


% This script computes the inequalities which will then be used as
% constraints in the optimiazion problem. 
% Reference: Teofilatto - Modified Routhian Algorithms Applied to Aircraft Stability           
% As of now it is adapted only to take into account a second order
% polynomial, however it is possible to implement higher order polynomials-
% In general the phugoid is ignored, since it does not pose particular
% problems in the flying qualities specifications.


%% Obtain the current frequency to adjust for the selected CAP
[~,zeta] = damp(Ac);
%% Data
n = 2;                                                                     % Order of the characteristic polynomial
%% Regional pole placement
alpha = acosd(AircraftData.DampingRatio);                                  % angle of the cone
CAP = AircraftData.CAP;                                                    % Minimum required CAP
% Compute the natural frequency pertaining to the selected CAP
omega_sp = sqrt((CAP*Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise)/(Aero.Gravity*LTI.Longitudinal.Ttheta2));

if LQR || CCD && (AircraftData.DampingRatio >= 0.76)
    x_1 = - omega_sp*AircraftData.DampingRatio;
elseif LQR || CCD && (AircraftData.DampingRatio < 0.76)
    x_1 = - omega_sp*abs(zeta(1));  
elseif ~LQR || ~CCD && (AircraftData.DampingRatio >= 0.76)
    x_1 = - omega_sp*AircraftData.DampingRatio;
elseif ~LQR || ~CCD && (AircraftData.DampingRatio < 0.76)
    x_1 = - omega_sp*abs(zeta(1)); 
end

%% Assemble the polynomial for further elaboration
p = [Psp.p0 Psp.p1 Psp.p2];
%% First condition - poles on left side of straight line x
%% Calculation of the first row of the Routhian
a2_calc = zeros(1,3);
for k = 1:1:3;
a2_calc(k) = p(1,k)*(factorial(n-(k-1))/(factorial(2-(k-1))*...
     factorial((n-(k-1))-(2-(k-1)))))*x_1^(2-(k-1));
end
a2 = sum(a2_calc);
a3 = 0;
%% Calculation of the second row of the Routhian
b1_calc = zeros(1,2);
for k = 1:2
b1_calc(k) = p(1,k)*(factorial(n-(k-1))/(factorial(1-(k-1))*...
                 factorial((n-(k-1))-(1-(k-1)))))*(x_1^(1-(k-1)));
end
b1 = sum(b1_calc);
b2 = 0;
b3 = 0;
%% Calculation of the third row of the Routhian
c1 = (a2*b1 - p(1)*b2)/b1;
c2 = 0;
c3 = 0;
%% Create the final matrix
RouthSP.Matrices.R_x = [p(1) a2 a3; 
                        b1 b2 b3;
                        c1 c2 c3];
%% Second condition - poles inside the cone of amplitude 2alfa
a = zeros(1,n+1);
for i = 1:n+1
    a(i) = p(i)*cos((n-(i-1))*alpha);
end

a0 = a(1); a1 = a(2); a2 = a(3);

b = zeros(1,n+1);
for i = 1:n+1
    b(i) = p(i)*sin((n-(i-1))*alpha);
end
b0 = b(1); b1 = b(2); b2 = b(3); 
%% Third row of the routhian
c0 = (a0*b1 - a1*b0)/b0;
c1 = (a0*b2 - a2*b0)/b0;
c2 = 0;
%% Fourth row of the Routhian
d0 = (b0*c1 - b1*c0)/c0;
d1 = (b0*c2 - b2*c0)/c0;
d2 = 0;
%% Fifth Row of the Routhian
e0 = (c0*d1 - c1*d0)/d0;
e1 = 0;
e2 = 0;
%% Sixth Row of the Routhian
f0 = (d0*e1 - d1*e0)/e0;
f1 = 0;
f2 = 0;
%% Assemble the Matrix
RouthSP.Matrices.R_a = [a0 a1 a2; 
                        b0 b1 b2;
                       -c0 c1 c2;
                       -d0 d1 d2;
                        e0 e1 e2;
                        f0 f1 f2];


end


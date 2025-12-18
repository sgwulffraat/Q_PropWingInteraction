%% Use this script to run AVL
% Specify wing geometry, airfoil and flight conditions
% Returns CL,CDi,CM and distributions

clear all
close all
%clc

AC.airfoil = 'NACA2412.dat' ;
AC.Aero.Alpha = 2;  

% Wing planform geometry 
%                x    y     z   chord(m)    twist angle (deg) 
AC.Wing.Geom = [0     0     0        3        0;
                0     5     0        3        0];
AC.Wing.Geom(2,3) = 0; % no dihedral

% Wing incidence angle (degree)
AC.Wing.inc  = 0;   
            
            
% Airfoil coefficients input matrix
%                    | ->     upper curve coeff.                <-|   | ->       lower curve coeff.       <-| 
% AC.Wing.Airfoils   = [0.191582926260265 0.205378131637689 0.217254661343811 0.196357232737729 0.195037765094341 0.237962384385464 -0.152221108431281 -0.106383264973415 -0.091536534456338 -0.103584829440280 -0.055750224281207 -0.104464358365136;
%                       0.191582926260265 0.205378131637689 0.217254661343811 0.196357232737729 0.195037765094341 0.237962384385464 -0.152221108431281 -0.106383264973415 -0.091536534456338 -0.103584829440280 -0.055750224281207 -0.104464358365136];
                   
AC.Wing.eta = [0;1];  % Spanwise location of the airfoil sections

                                
% Flight Condition
AC.Aero.rho   = 1.225;         % air density  (kg/m3)
AC.Aero.M     = 0.5;           % flight Mach number 
AC.Aero.V     = AC.Aero.M *344;            % flight speed (m/s)

%% 
tic
Res = Run_AVL(AC) ;%Q3D_solver(AC);
cd ..;
disp(Res)
toc
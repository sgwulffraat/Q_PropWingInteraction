%This script runs AVL and the Aero tool for the same 
% design and conditions such that the results can be compared

clear all
close all

%% Specify design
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
AC.Aero.alt = 10000;
%% Write design to mat file that can be used by aero tool

M = AC.Aero.M;
rho = AC.Aero.rho;
a = 344;

b = AC.Wing.Geom(2,2)*2;
c_r = AC.Wing.Geom(1,4);
c_t = AC.Wing.Geom(2,4);
le_t = AC.Wing.Geom(2,1);
alpha = AC.Wing.inc + AC.Wing.Aero.Alpha;



tic
Res = Run_AVL(AC) ;%Q3D_solver(AC);

disp(Res)
toc
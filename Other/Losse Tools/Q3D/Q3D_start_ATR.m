%% Aerodynamic solver setting
clear all
close all
clc
%cd('Storage')
file = open('Storage/ATR72.mat');
ATR = file.data;
%cd ..;

% Wing planform geometry 
%                x    y     z   chord(m)    twist angle (deg) 
AC.Wing.Geom = [0     0     0     ATR.wing.c_r        0;
               ATR.wing.sec3 - ATR.wing.sec1     ATR.wing.c_t         0];

% Wing incidence angle (degree)
AC.Wing.inc  = 1.5;   
            
            
% Airfoil coefficients input matrix
%                    | ->     upper curve coeff.                <-|   | ->       lower curve coeff.       <-| 
AC.Wing.Airfoils   = [0.2171    0.3450    0.2975    0.2685    0.2893  -0.1299   -0.2388   -0.1635   -0.0476    0.0797;
                      0.2171    0.3450    0.2975    0.2685    0.2893  -0.1299   -0.2388   -0.1635   -0.0476    0.0797];
                  
AC.Wing.eta = [0;1];  % Spanwise location of the airfoil sections

% Viscous vs inviscid
AC.Visc  = 1;              % 0 for inviscid and 1 for viscous analysis
AC.Aero.MaxIterIndex = 150;    %Maximum number of Iteration for the
                                %convergence of viscous calculation
                                
                                
% Flight Condition
AC.Aero.V     = ATR.fc.Vinf;            % flight speed (m/s)
AC.Aero.rho   = ATR.fc.rho;         % air density  (kg/m3)
AC.Aero.alt   = ATR.fc.alt;             % flight altitude (m)
AC.Aero.Re    = 2.3e7;        % reynolds number (bqased on mean aerodynamic chord)
AC.Aero.M     =  ATR.fc.M;           % flight Mach number 
% AC.Aero.CL    = 0.4;          % lift coefficient - comment this line to run the code for given alpha%
AC.Aero.Alpha = 10;             % angle of attack -  comment this line to run the code for given cl 


%% 
tic

Res = Q3D_solver_V2(AC);

toc
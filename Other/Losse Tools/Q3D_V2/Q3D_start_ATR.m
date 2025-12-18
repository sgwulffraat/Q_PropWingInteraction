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
AC.Wing.Geom(2,3) = 0; % no dihedral

% Wing incidence angle (degree)
AC.Wing.inc  = 0;   
            
            
% Airfoil coefficients input matrix
%                    | ->     upper curve coeff.                <-|   | ->       lower curve coeff.       <-| 
AC.Wing.Airfoils   = [0.207922311438262 0.247443782587100 0.300758886090819 0.463428791902207 0.212962729129603   -0.136363936938763 -0.161131174476813 -0.151113336511614 -0.363268073592457 0.074878337596517;
                      0.207922311438262 0.247443782587100 0.300758886090819 0.463428791902207 0.212962729129603   -0.136363936938763 -0.161131174476813 -0.151113336511614 -0.363268073592457 0.074878337596517];
                  
AC.Wing.eta = [0;1];  % Spanwise location of the airfoil sections

% Viscous vs inviscid
AC.Visc  = 1;              % 0 for inviscid and 1 for viscous analysis
AC.Aero.MaxIterIndex = 150;    %Maximum number of Iteration for the
                                %convergence of viscous calculation
                                
                                
% Flight Condition
AC.Aero.V     = ATR.fc.Vinf;            % flight speed (m/s)
AC.Aero.rho   = ATR.fc.rho;         % air density  (kg/m3)
AC.Aero.alt   = ATR.fc.alt;             % flight altitude (m)
AC.Aero.Re    = 1.7e7;        % reynolds number (bqased on mean aerodynamic chord)
AC.Aero.M     = 0.6 %ATR.fc.M;           % flight Mach number 
% AC.Aero.CL    = 0.4;          % lift coefficient - comment this line to run the code for given alpha%
AC.Aero.Alpha = 5;             % angle of attack -  comment this line to run the code for given cl 


%% 
tic

Res = Q3D_solver(AC);

toc
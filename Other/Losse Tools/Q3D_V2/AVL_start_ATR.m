%% Use this script to run AVL
% Gets its settings from the ATR72.mat file
% make sure to specify correct airfoil and desired AoA
clear all
close all
clc

%cd('Storage')
file = open('Storage/ATR72.mat');
ATR = file.data;
%cd ..;

AC.Aero.Alpha = 6;             % angle of attack 
AC.airfoil = 'NACA663-418.dat';

% Wing planform geometry 
%                x    y     z   chord(m)    twist angle (deg) 
AC.Wing.Geom = [0     0     0     ATR.wing.c_r        0;
               ATR.wing.sec3 - ATR.wing.sec1     ATR.wing.c_t         0];
AC.Wing.Geom(2,3) = 0; % no dihedral

% Wing incidence angle (degree)
AC.Wing.inc  = 0;   
            
            
% Airfoil coefficients input matrix
%                    | ->     upper curve coeff.                <-|   | ->       lower curve coeff.       <-| 
%AC.Wing.Airfoils   = [0.207922311438262 0.247443782587100 0.300758886090819 0.463428791902207 0.212962729129603   -0.136363936938763 -0.161131174476813 -0.151113336511614 -0.363268073592457 0.074878337596517;
%                      0.207922311438262 0.247443782587100 0.300758886090819 0.463428791902207 0.212962729129603   -0.136363936938763 -0.161131174476813 -0.151113336511614 -0.363268073592457 0.074878337596517];
                  
AC.Wing.eta = [0;1];  % Spanwise location of the airfoil sections

                                
% Flight Condition
AC.Aero.V     = ATR.fc.Vinf;            % flight speed (m/s)
AC.Aero.rho   = ATR.fc.rho;         % air density  (kg/m3)
AC.Aero.alt   = ATR.fc.alt;             % flight altitude (m)
AC.Aero.Re    = [];        % reynolds number (bqased on mean aerodynamic chord)
AC.Aero.M     = ATR.fc.M;            % flight Mach number 

%% 
tic

Res = Run_AVL(AC);

toc
% RUNSIM  Landing gear kinematic analysis run file 
%  set the input file and the required bogie here

clear all
close all
clc
set(0,'DefaultFigureVisible','on');

% --- landing gear data file input ---
file = '../../A320-200.xml';
path = '';

selectedBogie = 0;  % select one of the bogies from the file
selectedType = 'Wing'; % can be Wing, Nose or Fuse

% --- initial conditions ---
% drop test 1 settings
time2(1) = 4;
model(1) = {'LandingGearModel'};
InitialTruckAngle(1) = 10;
DropTDVelocity = 10*0.3048; % [m/s]
g = 9.80665;
DropHeight = 0.5 * DropTDVelocity^2 / g;
AddGnd(1) = {'Gnd'};
FixLock(1) = 1;
Omegaspinup(1) = 0;

% drop test 2 settings
time2(2) = 4;
model(2) = {'LandingGearModel'};
InitialTruckAngle(2) = 10;
AddGnd(2) = {'Gnd'};
FixLock(2) = 1;
Omegaspinup(2) = 1; % times approach speed

% retraction settings
time2(3) = 15;
model(3) = {'LandingGearRetractionModel'};
InitialTruckAngle(3) = 10;
AddGnd(3) = {''}; % leave out ground
FixLock(3) = 0;
Omegaspinup(3) = 0;

% actuator controller parameters may need to be adjusted accordingly

lg = loadxml([path file]);
buildsimmechanicsmodel
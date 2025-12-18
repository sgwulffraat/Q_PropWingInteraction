function [AC] = ACWing(obj,Altitude,GroundEffect,Symmetric,Mach,FlapDeflection,SlatDeflection,AircraftData,Aero)
%--------------------------------------------------------------------------
% This MATLAB determins the aerodynamic center of a forward swept wing. In
% the latter case the digitized carpet plots cannot be adressed.
%
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Obtain the required aircraft parameters, write the airfoils to the AVL 
% folder

% Obtain the wing
Wing = obj.Aircraft.findPart('MainWing');

% Obtain the LEMAC and the MAC
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

%Clean AVL Directory
AVLDir = strcat('External',filesep,'AVL',filesep);

delete([AVLDir AircraftData.RandomString '*.dat']);
delete([AVLDir AircraftData.RandomString '*.avl']);
delete([AVLDir AircraftData.RandomString '*.key']);
if ismac
    warning off;
    delete([AVLDir AircraftData.RandomString 'fort.6']);
    warning on;
end

%create a handle to AVLVLM, to access its methods and use customized
%input
obj2 = obj.Controller.getModuleHandle('AVLVLM');
obj2.Data.FileId = AircraftData.RandomString;
% Create aircraft geometry input
[Input,airfoilList,controlList] = obj2.createInput(AVLDir);
obj2.writeAirfoils(AVLDir,airfoilList);
Input.Mach = Mach;
Input.Symmetry = [Symmetric GroundEffect Altitude];

%% Write AVL input file

% Define AVLInput dependent variables
inputFile = [AircraftData.RandomString '_' Input.Name '.avl'];
Input.Surface(1).Angle = 0;
Input.Surface(2).Angle = 0;
if strcmp(obj.Aircraft.Type, 'ThreeSurface')
Input.Surface(3).Angle = 0;
end

for i = 1:length(controlList)
	if strcmp(controlList(i), 'flap')
		deflections(i) = FlapDeflection;
	elseif strcmp(controlList(i), 'slat')
		deflections(i) = SlatDeflection;
	elseif strcmp(controlList(i), 'aileron')
		deflections(i) = 0;
	else deflections(i) = 0;
	end
end

% Write the AVL input file
obj2.writeInput(Input,AVLDir,inputFile);

%% Run AVL and read the output file

% Define AVLRun specific variables
AOA = 0;

% Write .key file and run AVl
results = obj2.runAVL('alpha',Input,AVLDir,inputFile,AOA,controlList,deflections,false);

%Delete .data, .key and .avl files
delete([AVLDir obj2.Data.FileId '*.dat']);
delete([AVLDir obj2.Data.FileId '*.avl']);
delete([AVLDir obj2.Data.FileId '*.key']);
if ismac
    warning off;
    delete([AVLDir obj2.Data.FileId 'fort.6']);
    warning on;
end

AC = results(1).Xnp;
end
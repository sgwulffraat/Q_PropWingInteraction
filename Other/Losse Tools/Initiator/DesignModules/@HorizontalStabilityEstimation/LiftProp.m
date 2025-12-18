function [Lift_Slipstream CL_Slipstream CL_Alpha_Slipstream] = LiftProp(obj,Altitude,Thrust,V0,AoA)
	%% Determine zero-lift AoA with flaps deflected
	
	% clean AVL directory
	AVLDir = strcat('External',filesep,'AVL',filesep);

	%create a handle to AVLVLM, to access its methods and use customized
	%input
	obj2 = obj.Controller.getModuleHandle('AVLVLM');
	obj2.Data.FileId = obj.AircraftData.RandomString;
	% Create aircraft geometry input
	[Input,airfoilList,controlList] = obj2.createInput(AVLDir);
	obj2.writeAirfoils(AVLDir,airfoilList);

	% Define the AVL input constraints
	inputFile = [obj.AircraftData.RandomString '_' Input.Name '.avl'];

	% Just to be sure:
	GroundEffect = 0;
	Altitude = 0;
	Symmetric = 1;
	Input.Symmetry = [Symmetric GroundEffect Altitude];

	% Write the AVL input file
	obj2.writeInput(Input,AVLDir,inputFile);
	deflections = zeros(length(controlList));

	%Run AVL
	results = obj2.runAVL('normal',Input,AVLDir,inputFile,0,controlList,deflections,false);
	Alpha_CL_zero = results(1).Alpha;

	delete([AVLDir obj.AircraftData.RandomString '*.dat']);
	delete([AVLDir obj.AircraftData.RandomString '*.avl']);
	delete([AVLDir obj.AircraftData.RandomString '*.key']);
	if ismac
	    warning off;
	    delete([AVLDir obj.AircraftData.RandomString 'fort.6']);
	    warning on;
	end

	%% Determine DeltaV
	ATM = Atmosphere(Altitude);
	DeltaV = -V0/2 + sqrt((V0/2)^2 + Thrust/(2*ATM.Density*obj.AircraftData.PropDiameter));

	%% Determine Lift due to propeller Slipstream and convert to CL

	%Lift due to propeller slipstream
	Lift_Slipstream = obj.AircraftData.NumberOfEngines * ATM.Density * (V0 + DeltaV)^2 * pi/4 * obj.AircraftData.PropDiameter^2 * sind(AoA-Alpha_CL_zero);

	%CL due to propeller slipstream
	CL_Slipstream = Lift_Slipstream/(1/2 * ATM.Density * V0^2 * Input.Reference(1));

	%CL Alpha due to propeller slipstream
	CL_Alpha_Slipstream = (CL_Slipstream(2)-CL_Slipstream(1))/(AoA(2)-AoA(1));
end

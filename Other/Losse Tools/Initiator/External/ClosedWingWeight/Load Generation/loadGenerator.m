function Loads = loadGenerator(Input)
% The load generation module uses AVL to determine the aerodynamic loads acting on the wing sections 
% disp('Starting Load Generation')
% tic

AVLDir = './Load Generation/AVLFiles/'; % Specify the AVL working directory

% Delete all previous files from the AVL working directory
delete(strcat(AVLDir,'*.dat')); 
delete(strcat(AVLDir,'*.avl'));
delete(strcat(AVLDir,'*.key'));

copyfile('./Input/AirfoilData/*.dat',AVLDir); % Copy the airfoil data files to the AVL directory

if Input.Variables.Trim == 1
    Input = addControlSections(Input); % Add additional sections at the boundaries of the control surfaces
end

FileName = 'PrandtlPlane'; % Specify the file name used for the AVL input and output files

writeInputFile(Input,AVLDir,FileName); % Write the AVL input file using the Input data structure

writeKeyFile(Input,AVLDir,FileName); % Write the AVL execution file from the Input data structure

cd(AVLDir); % Change to the AVL working directory
[~,~] = jsystem(sprintf('avl<%s.key>NUL',FileName)); % Run AVL with the create input and key files
cd(['..',filesep,'..']) % Return to the current working directory

Loads = parseResults(AVLDir,FileName); % Retrieve the loads from the AVL output files

% disp('Finished Load Generation')
% toc

end
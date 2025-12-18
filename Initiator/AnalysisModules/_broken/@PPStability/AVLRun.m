function [OutputFile] = AVLRun(obj,Aero,Aircraft,AOA,CL,Dir,Elevator,FileName,Flap,OutputFormat,Slat,TrimCase)
%--------------------------------------------------------------------------
% This MATLAB script writes the key file for AVL. In this file, runcase
% variables, such as angle of attack, deflections of high-lift devices are
% specified. The output of this file an output file created with AVL. The 
% AVL output file is later read into MATLAB.
%
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Write the AVL key file

% Define the output format command
if strcmp(OutputFormat,'StabilityDerivatives') == 1
    OutputCommand = 'st';
elseif strcmp(OutputFormat,'SurfaceForces') == 1
    OutputCommand = 'fn';
elseif strcmp(OutputFormat,'StripForces') == 1
    OutputCommand = 'fs';
end

% Move to AVL directory
cd(Dir.AVLDir)

% Define the execute command
KeyFile = sprintf('%s.key',Aircraft.RandomString);
Execute = sprintf('avl<%s.key>%s_Echo.txt',Aircraft.RandomString,Aircraft.RandomString);
OutputFile = sprintf('%s_%s.txt',Aircraft.RandomString,OutputFormat);

% Write AVL key file   
fid = fopen(KeyFile, 'wt');

fprintf(fid, 'LOAD %s\n', FileName);

%Disable graphics
fprintf(fid, 'PLOP\ng\n\n');

%Open the OPER menu
fprintf(fid, '%s\n', 'OPER');   

%Define the run case
if strcmp(TrimCase,'alpha') == 1
    fprintf(fid,'%s\n','a');
    fprintf(fid,'%s\n','a');
    fprintf(fid,'%g\n',AOA);
elseif strcmp(TrimCase,'cl') == 1
    fprintf(fid,'%s\n','c1');
    fprintf(fid,'%s\n','cl');
    fprintf(fid,'%g\n\n',CL);
end    

if Elevator ~= 0
    fprintf(fid,'%s\n','d1');
    fprintf(fid,'%s\n','d1');
    fprintf(fid,'%g\n',Elevator);   
else
    fprintf(fid,'%s\n','d1');
    fprintf(fid,'%s\n','d1');
    fprintf(fid,'%g\n',Flap*Aero.FlapCorrection);                
    fprintf(fid,'%s\n','d2');
    fprintf(fid,'%s\n','d2');
    fprintf(fid,'%g\n',Slat);    
end

% Run the case
fprintf(fid, '%s\n', 'x');

% Save the strip Data
fprintf(fid, '%s\n', OutputCommand);
fprintf(fid, '%s\n\n', OutputFile);

% Quit Program
fprintf(fid, 'Quit\n');      

% Execute AVL
[~,~] = jsystem(Execute);
fclose(fid);   
    
% Move back to the home directory
cd(Dir.HomeDir)

end
function [AOA] = getAlpha(obj,Input,CL_AOA,CLa)


% This functions lets one run AVL at a speficied CL to obtain the
% accosiated angle of attack



% Input:
% CL_AOA: Is the CL at which the angle of attack should be retrieved
% CLa: Airfoil lift curve slope [rad]

% Output:
% AOA = Angle of Attack [deg]

fileName = [obj.Data.FileId '_aircraft.avl'];                              % Random file name
Mach = Input.Mach;                                                         % Mach number at which AVL is ran  
obj.writeAirfoils(Input);                                                  % Creates airfoil coordinate files in AVL directory

Claf =CLa/(2*pi);                                                          % Claf in an input to AVL. its the given ratio
Claf = roundn(Claf,-3);

AVLDir = Input.AVLDir;                                                     % Retrieve AVL directory path
fid = fopen(strcat(AVLDir,fileName),'w');                                  % Create .AVL file
fprintf(fid,'%s\n',Input.Wing.Name);
fprintf(fid,'# Mach\n%g\n',Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',Input.Symmetry);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);
fprintf(fid,'SURFACE\n%s\n',Input.Wing.Name);
fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',...
Input.Surface.Nchord,Input.Surface.Cspace,...
Input.Surface.Nspan,Input.Surface.Sspace);
fprintf(fid,'ANGLE\n%0.5f\n',Input.Wing.Orientation(2));

    for j = 1:length(Input.Wing.Sections)
        fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
        fprintf(fid,'%g %g %g %g %g\n',...
            Input.Wing.Sections(j).Position,...
            Input.Wing.Sections(j).Chord,...
            Input.Wing.Sections(j).Twist);
                                                                           %Length of CLa is equal to the length of Input.Surface.Section
            fprintf(fid,'CLAF\n%g\n',Claf(j));                             %Note: The wing lift curve slope is used since the airfoils are                                             
                                                                           %implemented within the wing and we are interested in the wing lift.
        fprintf(fid,'AFILE\n%s_%s\n',obj.Data.FileId,Input.Wing.Sections(j).Name);
        fprintf(fid,'\n');
    end
fclose(fid);

%% Create Key file
fid = fopen(strcat(AVLDir,obj.Data.FileId,'_run.key'),'w');                % Create the Key file to give AVL its commands.
fprintf(fid,'%s %s \n','LOAD',fileName);
fprintf(fid,'%s \n','OPER');
fprintf(fid,'%s \n','M');
fprintf(fid,'%s \n','MN');                                                 % Note: MN is required to make AVL use the Mach number. The on in the 
fprintf(fid,'%0.5f \n',Mach);                                              % .AVL input is being ommitted strangely
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n','A');
fprintf(fid,'%s \n','C');
fprintf(fid,'%0.5f \n',CL_AOA);                                                                                                                                                                                                                                                                                  
fprintf(fid,'%s \n','X');
fprintf(fid,'%s  %s \n','FT', strcat(obj.Data.FileId,'_out.dat'));
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n','QUIT');
fclose(fid);
%% Run AVL
cd(AVLDir);
if ispc
    [~,~] = dos(sprintf('avl<%s_run.key>NUL',obj.Data.FileId));
elseif ismac
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    setenv('DYLD_LIBRARY_PATH', '/usr/local/bin')
    [~,~] = unix(sprintf('./avl_mac<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
elseif isunix
    % workaround for bug,
    % source: www.mathworks.co.uk/matlabcentral/answers/44388#answer_56185
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    [~,~] = unix(sprintf('avl<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
else
    error('AVL not available on this machine');
end
 cd(strcat('..',filesep,'..'));
 
%% Extract Angle of Attack
f = fopen(strcat(AVLDir,obj.Data.FileId,'_out.dat'));                      % Open output file which contains total forces

% Go through the file...
while true
    % Get a line
    line = fgetl(f);

    % Have we reached the end of the file? Get out then
    if line == -1
        break
    end

    % If we find a line with the Alpha string in it...
    if ~isempty(strfind(line, 'Alpha'))

        % Strip out all spaces
        line = strrep(line, ' ', '');

        % Find the pattern discussed above
        cel = regexp(line, 'Alpha+=-*[0-9]*\.*[0-9]*', 'match');

        % Remove the Alpha= string
        cel = strrep(cel, 'Alpha=', '');

        % Convert the string value into a numeric value and store 
        % this in a variable called value
        AOA = str2double(cel);
        % Get out of the loop
        break;
    end
end

% Close the file
fclose(f);


%% clean AVL directory
delete([AVLDir obj.Data.FileId '*.dat']);
delete([AVLDir obj.Data.FileId '*.avl']);
delete([AVLDir obj.Data.FileId '*.key']);
if ismac
    warning off;
    delete([AVLDir obj.Data.FileId 'fort.6']);
    warning on;
end
end

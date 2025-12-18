function [Yle_wing,Spanloading,CL] = AVLspanloading(obj,Input,CLa,AOA)

% This function runs AVL from within the Matlab environment

% Input: 
% Cla: Aifoil lift curve slope [rad]
% AOA: Angle of attack at which AVL should be running [degrees]


% Output:
% CL: Wing CL as specified AOA
% Spanloading: Spanwise variation of local wing Cl
% Yle_wing: the normalized position vector which belongs to the spanloading

fileName = [obj.Data.FileId '_aircraft.avl'];                              % Random file name
NsWing = Input.Surface.Nspan;                                              % Number of vortices along wing span
Mach = Input.Mach;                                                         % Mach number at which AVL is ran  


AVLDir = Input.AVLDir;                                                     % Retrieve AVL directory path
obj.writeAirfoils(Input);                                                  % Creates airfoil coordinate files in AVL directory
obj.writeInput(Input,fileName,CLa)                                         % Creates AVL Input file in AVL directory


%% Create Key file
fid = fopen(strcat(AVLDir,obj.Data.FileId,'_run.key'),'w');                % Create the Key file to give AVL its commands. 
fprintf(fid,'%s %s \n','LOAD',fileName);
fprintf(fid,'%s \n','OPER');
fprintf(fid,'%s \n','M');
fprintf(fid,'%s \n','MN');                                                 % Note: MN is required to make AVL use the Mach number. The on in the 
fprintf(fid,'%0.5f \n',Mach);                                              % .AVL input is being ommitted strangely
fprintf(fid,'%s \n',' ');
fprintf(fid,'%s \n','A');
fprintf(fid,'%s \n','A');
fprintf(fid,'%0.5f \n',AOA);
fprintf(fid,'%s \n','X');
fprintf(fid,'%s  %s \n','FS', strcat(obj.Data.FileId,'_out.dat'));
fprintf(fid,'%s  %s \n','FT', strcat(obj.Data.FileId,'_total.dat'));
fprintf(fid,'%s \n',' ');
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
 
A = importdata(strcat(AVLDir,obj.Data.FileId,'_out.dat'),' ' ,NsWing);
Spanloading(1,:) = A.data(:,8);                                            % Normal to freestream, A.data(:,7)= normal to wing leading edge           
Yle_wing = A.data(:,2);
Spanloading(1,1) = interp1(Yle_wing(2:end),Spanloading(2:end),0,'linear','extrap'); % Weird behavior seems to occur at the root local cl. This depends on Nspan(AVLspanwisepanels)
                                                                                    % Therefore the root value of the spanloading has been extrapolated from the rest of the spanloading

f = fopen(strcat(AVLDir,obj.Data.FileId,'_total.dat'));

% Go through the output file containing the total forces...
while true
    % Get a line
    line = fgetl(f);

    % Have we reached the end of the file? Get out then
    if line == -1
        break
    end

    % If we find a line with the Alpha string in it...
    if ~isempty(strfind(line, 'CLtot'))

        % Strip out all spaces
        line = strrep(line, ' ', '');

        % Find the pattern discussed above
        cel = regexp(line, 'CLtot+=-*[0-9]*\.*[0-9]*', 'match');

        % Remove the Alpha= string
        cel = strrep(cel, 'CLtot=', '');

        % Convert the string value into a numeric value and store 
        % this in a variable called value
        CL = str2double(cel);                                              % Wing CL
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
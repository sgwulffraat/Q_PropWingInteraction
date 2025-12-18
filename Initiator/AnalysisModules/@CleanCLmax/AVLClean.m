function [Yle_wing,Spanloading,CL] = AVLClean(obj,Input,CLa,AOA)

fileName = [obj.Data.FileId '_aircraft.avl'];
AVLDir = Input.AVLDir;                                                     % Retrieve AVL directory path

%% Write Airfoils to AVL directory
for i = 1:length(Input.airfoilList)
    AF = Airfoil(obj.Controller,Input.airfoilList{i});
    afData = AF.SourceData;
    filePath = strcat(AVLDir,obj.Data.FileId,'_',Input.airfoilList{i},'.dat');
    fid = fopen(filePath,'w');
    for j = 1:size(afData,1)
        fprintf(fid,'%g %g\n',afData(j,:));
    end
    fclose(fid);
end
%% Write Input file to AVL directory
Claf =CLa/(2*pi);
Claf = roundn(Claf,-3);
fid = fopen(strcat(AVLDir,fileName),'w');
fprintf(fid,'%s\n',Input.Name);
fprintf(fid,'# Mach\n%g\n',Input.Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',Input.Symmetry);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);
fprintf(fid,'SURFACE\n%s\n',Input.Surface.Name);
fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',...
    Input.Surface.Nchord,Input.Surface.Cspace,...
    Input.Surface.Nspan,Input.Surface.Sspace);
fprintf(fid,'ANGLE\n%g\n',Input.Surface.Orientation(2));

for j = 1:length(Input.Surface.Section)
    fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
    fprintf(fid,'%g %g %g %g %g\n',...
        Input.Section(j).Position,...
        Input.Section(j).Chord,...
        Input.Section(j).Ainc);
    fprintf(fid,'CLAF\n%g\n',Claf(j));
    
    %end
    fprintf(fid,'AFILE\n%s_%s\n',obj.Data.FileId,Input.Section(j).Afile);
    fprintf(fid,'\n');
end
fclose(fid);
%% Create Key file
fid = fopen(strcat(AVLDir,obj.Data.FileId,'_run.key'),'w');
fprintf(fid,'%s %s \n','LOAD',fileName);
fprintf(fid,'%s \n','OPER');
fprintf(fid,'%s \n','M');
fprintf(fid,'%s \n','MN');
fprintf(fid,'%0.5f \n',Input.Mach);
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
    [~,~] = jsystem(sprintf('avl<%s_run.key>NUL',obj.Data.FileId));
elseif ismac
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    setenv('DYLD_LIBRARY_PATH', '/usr/local/bin')
    [~,~] = jsystem(sprintf('./avl_maci64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
elseif isunix
    % workaround for bug,
    % source: www.mathworks.co.uk/matlabcentral/answers/44388#answer_56185
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    [~,~] = jsystem(sprintf('./avl_glnxa64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
else
    error('AVL not available on this machine');
end

cd(strcat('..',filesep,'..'));

A = importdata(strcat(AVLDir,obj.Data.FileId,'_out.dat'),' ' ,20);
Spanloading(1,:) = A.data(:,8);
Yle_wing = A.data(:,2);

% Remove any NaN values in AVL output
Yle_wing(isnan(Yle_wing)) = [];
Spanloading(isnan(Spanloading)) = [];

% Fix the Spanloading at the root
Spanloading(1,1) = interp1(Yle_wing(2:end),Spanloading(2:end),0,'linear','extrap');

% Retrieve inviscid CL from AVL output file
f = fopen(strcat(AVLDir,obj.Data.FileId,'_total.dat'));

% Go through the file...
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
        CL = str2double(cel);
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

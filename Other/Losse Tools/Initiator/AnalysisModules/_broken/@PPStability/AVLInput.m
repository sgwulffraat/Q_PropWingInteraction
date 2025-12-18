function AVLInput(obj,Aircraft,Altitude,CanardIncidence,Dir,FileName,GroundEffect,Input,Mach,TailIncidence,WingIncidence,FileId)
%--------------------------------------------------------------------------
% This MATLAB script writes the input file for AVL. Dependent on the input
% parameters it is possible to adjust the incidence angle of the
% stabilizing surfaces (i.e canard and horizontal stabilizer surface). If
% the analysis is to be performed in or outside the ground effect region is
% specified in the AVL input file. When in ground effect is chosen also an
% altitude is defined.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Obtain the required aircraft parameters and obtain the airfoil 
% information

% Obtain the wing airfoils
if  strcmp(obj.Aircraft.Type,'Prandtl')
    Wing = obj.Aircraft.Parts.MainWing.FrontWing;
    rootAirfoil = sprintf('%s_%s.dat',Aircraft.RandomString,Wing.Sections(1).Name);
    tipAirfoil = sprintf('%s_%s.dat',Aircraft.RandomString,Wing.Sections(2).Name);
end

% Obtain the stabilizing surface(s) airfoil(s)
% Obtain the stabilizing surface(s)
if strcmp(obj.Aircraft.Type,'Prandtl') ==1
    HorizontalStabilizer = obj.Aircraft.Parts.MainWing.RearWing;
    tailAirfoil = sprintf('%s_%s.dat',Aircraft.RandomString,HorizontalStabilizer.Sections(1).Name);
end

%% Write the AVL input file

% Define filenames
AVLName = sprintf('%s',Aircraft.Name);

% Move to AVL directory
cd(Dir.AVLDir)
    
% General data
fid = fopen(strcat(Dir.AVLDir,FileName),'wt');
fprintf(fid,'%s\n',AVLName);
fprintf(fid,'# Mach\n%g\n',Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',[1 GroundEffect Altitude]);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);


% Vertical fin 1
for i = 1;
    fprintf(fid,'SURFACE\n%s\n',Input.Surface(i).Name);
    fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',...
        Input.Surface(i).Nchord,Input.Surface(i).Cspace,...
        Input.Surface(i).Nspan,Input.Surface(i).Sspace);
    fprintf(fid,'ANGLE\n%g\n',Input.Surface(i).Angle);
    fprintf(fid,'COMPONENT\n%i\n',Input.Surface(i).Component);
    if isfield(Input.Surface(i),'Yduplicate') && ~isempty(Input.Surface(i).Yduplicate)
        fprintf(fid,'YDUPLICATE\n%g\n',Input.Surface(i).Yduplicate);
    end
       for j = 1:length(Input.Surface(i).Section)
        fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
        fprintf(fid,'%g %g %g %g %g\n',...
            Input.Surface(i).Section(j).Position,...
            Input.Surface(i).Section(j).Chord,...
            Input.Surface(i).Section(j).Ainc);
        if isfield(Input.Surface(i).Section(j),'Claf')
            fprintf(fid,'CLAF\n%g\n',Input.Surface(i).Section(j).Claf);
        end
        fprintf(fid,'AFILE\n%s_%s\n',FileId,Input.Surface(i).Section(j).Afile);
        if isfield(Input.Surface(i).Section(j),'Control') && ...
                ~isempty(Input.Surface(i).Section(j).Control)
            for k = 1:length(Input.Surface(i).Section(j).Control)
                fprintf(fid,'CONTROL\n%s %g %g %g %g %g %g\n',...
                    Input.Surface(i).Section(j).Control(k).Name,...
                    Input.Surface(i).Section(j).Control(k).Gain,...
                    Input.Surface(i).Section(j).Control(k).Xhinge,...
                    [0 0 0],...
                    Input.Surface(i).Section(j).Control(k).SgnDup);
            end
        end
        fprintf(fid,'\n');
    end
end

% Wing surface
for i = 2;
    fprintf(fid,'SURFACE\nMain Wing\n');
    fprintf(fid,'# Nchord Cspace Nspan Sspace\n%g %g %g %g\n',...
        Input.Surface(i).Nchord,Input.Surface(i).Cspace,...
        Input.Surface(i).Nspan,Input.Surface(i).Sspace);
    fprintf(fid,'ANGLE\n%g\n',WingIncidence);
    fprintf(fid,'Component\n%g\n\n',Input.Surface(i).Component);

    % Wing root section
    fprintf(fid,'Section\n');
    fprintf(fid,'# Xle Yle Zle Chord Ainc\n%g %g %g %g %g\n',...
        Input.Surface(i).Section(1).Position,...
        Input.Surface(i).Section(1).Chord,...
        0);
    fprintf(fid,'AFILE\n%s\n',rootAirfoil);
    fprintf(fid,'CONTROL\n');
    fprintf(fid,'FLAP %g %g %g %g %g %g\n',[1 0.8 0 0 0 1]);
    fprintf(fid,'CONTROL\n');
    fprintf(fid,'SLAT %g %g %g %g %g %g\n\n',[1 -0.1 0 0 0 1]);

    % Wing tip section
    fprintf(fid,'Section\n');
    fprintf(fid,'# Xle Yle Zle Chord Ainc\n%g %g %g %g %g\n',...
        Input.Surface(i).Section(2).Position,...
        Input.Surface(i).Section(2).Chord,...
        0);
    fprintf(fid,'AFILE\n%s\n',tipAirfoil);
    fprintf(fid,'CONTROL\n');
    fprintf(fid,'SLAT 1 -0.1 0 0 0 1\n\n');   
end

if strcmp(obj.Aircraft.Type,'Prandtl') == 1
    for i = 3;
        % Horizontal stabilizer surface = rear wing 
        fprintf(fid,'SURFACE\nRearWing\n');
        fprintf(fid,'# Nchord Cspace Nspan Sspace\n%g %g %g %g\n',...
            Input.Surface(i).Nchord,Input.Surface(i).Cspace,...
            Input.Surface(i).Nspan,Input.Surface(i).Sspace);
        fprintf(fid,'ANGLE\n%g\n',TailIncidence);
        fprintf(fid,'Component\n%g\n\n',Input.Surface(2).Component);

        % Horizontal stabilizer root section
        fprintf(fid,'Section\n');
        fprintf(fid,'# Xle Yle Zle Chord Ainc\n%g %g %g %g %g\n',...
            Input.Surface(i).Section(1).Position,...
            Input.Surface(i).Section(1).Chord,...
            Input.Surface(i).Section(1).Ainc);
        fprintf(fid,'AFILE\n%s\n',tailAirfoil);
        fprintf(fid,'CONTROL\n');    
        fprintf(fid,'# Name Gain Xhinge XYZhvec SgnDup\nELEVATOR %1.0f %1.1f %1.0f %1.0f %1.0f %1.0f\n\n',[1 Aircraft.ElevatorHinge 0 0 0 1]);    

        % Horizontal stabilizer tip section
        fprintf(fid,'Section\n');
        fprintf(fid,'# Xle Yle Zle Chord Ainc\n%g %g %g %g %g\n',...
            Input.Surface(i).Section(2).Position,...
            Input.Surface(i).Section(2).Chord,...
            Input.Surface(i).Section(2).Ainc);
        fprintf(fid,'AFILE\n%s\n',tailAirfoil);
        fprintf(fid,'CONTROL\n');    
        fprintf(fid,'# Name Gain Xhinge XYZhvec SgnDup\nELEVATOR %1.0f %1.1f %1.0f %1.0f %1.0f %1.0f\n\n',[1 Aircraft.ElevatorHinge 0 0 0 1]); 
    end
end

% Write MainWingConnector data
for i = 4;
    fprintf(fid,'SURFACE\n%s\n',Input.Surface(i).Name);
    fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',...
        Input.Surface(i).Nchord,Input.Surface(i).Cspace,...
        Input.Surface(i).Nspan,Input.Surface(i).Sspace);
    fprintf(fid,'ANGLE\n%g\n',Input.Surface(i).Angle);
    fprintf(fid,'COMPONENT\n%i\n',Input.Surface(i).Component);
    if isfield(Input.Surface(i),'Yduplicate') && ~isempty(Input.Surface(i).Yduplicate)
        fprintf(fid,'YDUPLICATE\n%g\n',Input.Surface(i).Yduplicate);
    end
       for j = 1:length(Input.Surface(i).Section)
        fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
        fprintf(fid,'%g %g %g %g %g\n',...
            Input.Surface(i).Section(j).Position,...
            Input.Surface(i).Section(j).Chord,...
            Input.Surface(i).Section(j).Ainc);
        if isfield(Input.Surface(i).Section(j),'Claf')
            fprintf(fid,'CLAF\n%g\n',Input.Surface(i).Section(j).Claf);
        end
        fprintf(fid,'AFILE\n%s_%s\n',FileId,Input.Surface(i).Section(j).Afile);
        if isfield(Input.Surface(i).Section(j),'Control') && ...
                ~isempty(Input.Surface(i).Section(j).Control)
            for k = 1:length(Input.Surface(i).Section(j).Control)
                fprintf(fid,'CONTROL\n%s %g %g %g %g %g %g\n',...
                    Input.Surface(i).Section(j).Control(k).Name,...
                    Input.Surface(i).Section(j).Control(k).Gain,...
                    Input.Surface(i).Section(j).Control(k).Xhinge,...
                    [0 0 0],...
                    Input.Surface(i).Section(j).Control(k).SgnDup);
            end
        end
        fprintf(fid,'\n');
    end
end

% fclose file
fclose(fid);  
    
% Move back to the home directory
cd(Dir.HomeDir)

end
function writeInputFile(Input,AVLDir,FileName)
%writeInputFile writes the input file for AVL in the correct format

Nchord = 20; % Specify the number of chordwise vortices 
Cspace = 1; % Specify chordwise vortex distribution, 0 for equal, 1 for cosine, 2 for sine
Nspan = 20; % Specify the number of spanwise vortices 
Sspace = 0; % Specify spanwise vortex distribution, 0 for equal, 1 for cosine, 2 for sine

fid = fopen(strcat(AVLDir,FileName,'.avl'),'w'); % Open an empty .avl file 
fprintf(fid,'%s\n',FileName); % Write the name of the current configuration
fprintf(fid,'# Mach\n%g\n',Input.Variables.Mach); % Write the design Mach number to the file
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',[1 0 0]); % Write the symmetry settings to the file
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Variables.RefSizes); % Write the reference parameters to the file 
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.Variables.RefPoint); % Write the reference point in global x,y,z to the file

FieldNames = fieldnames(Input.Geometry); % Retrieve the names of the different wing surfaces
for i = 1:length(FieldNames) % Loop through all wing surfaces
    if Input.Geometry.(FieldNames{i}).Sections{1}.Position(2) > Input.Geometry.(FieldNames{i}).Sections{2}.Position(2) 
        Input.Geometry.(FieldNames{i}).Sections = flip(Input.Geometry.(FieldNames{i}).Sections,2); % Flip the order of sections to run in ascending global y-coordinate
    end
    fprintf(fid,'SURFACE\n%s\n',FieldNames{i}); % Write the SURFACE header to the file
    fprintf(fid,'# Nchord Cspace\n%i %i\n',Nchord,Cspace); % Write the number of chordwise vortices and their spacing to the file
    fprintf(fid,'ANGLE\n%g\n',0); % Write the angle of the surface to the file
    fprintf(fid,'COMPONENT\n%i\n',1); % Write the component segment number to the file
    for j = 1:length(Input.Geometry.(FieldNames{i}).Sections) % Loop through all sections of the current surface
        if j ~= length(Input.Geometry.(FieldNames{i}).Sections)
            NspanLoc = round(Nspan * ...
                (norm(Input.Geometry.(FieldNames{i}).Sections{j+1}.Position - Input.Geometry.(FieldNames{i}).Sections{j}.Position))/...
                (norm(Input.Geometry.(FieldNames{i}).Sections{end}.Position - Input.Geometry.(FieldNames{i}).Sections{1}.Position))); % Determine the number of spanwise vortices required for the current section by comparing it's length to the overall surface length
            fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc Nspan Sspace\n'); % Write the SECTION header to the file
            fprintf(fid,'%g %g %g %g %g %i %i\n',...
                Input.Geometry.(FieldNames{i}).Sections{j}.Position,...
                Input.Geometry.(FieldNames{i}).Sections{j}.Chord,...
                Input.Geometry.(FieldNames{i}).Sections{j}.Twist,...
                NspanLoc,Sspace); % Write the section position, chord length, twist angle, number of spanwise vortices and their distribution to the file
        else
            fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n'); % Write the SECTION header to the file
            fprintf(fid,'%g %g %g %g %g\n',...
                Input.Geometry.(FieldNames{i}).Sections{j}.Position,...
                Input.Geometry.(FieldNames{i}).Sections{j}.Chord,...
                Input.Geometry.(FieldNames{i}).Sections{j}.Twist); % Write the section position, chord length and twist angle to the file for the last section of the current wing surface
        end
        fprintf(fid,'AFILE\n%s\n',strcat(Input.Geometry.(FieldNames{i}).Sections{j}.Airfoil{1},'.dat')); % Write the airfoil name for the current section to the file
        if isfield(Input.Geometry.(FieldNames{i}).Sections{j},'Elevator') % Check if an elevator is defined for the current section
                fprintf(fid,'CONTROL\nelevator %g %g %g %g %g %g\n',...
                    Input.Geometry.(FieldNames{i}).Sections{j}.Elevator); % If an elevator is defined for the current section, write it's properties to the file
        end
        fprintf(fid,'\n');
    end
end

fclose(fid); % Close the AVL input file

end
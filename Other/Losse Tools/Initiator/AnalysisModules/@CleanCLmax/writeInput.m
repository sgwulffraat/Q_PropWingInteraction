function writeInput(obj,Input,fileName,CLa)
%WRITEINPUT writes AVL input file


Claf =CLa/(2*pi);                                                          % Claf in an input to AVL. its the given ratio
Claf = roundn(Claf,-3);

AVLDir = Input.AVLDir;                                                     % Retrieve AVL directory path

fid = fopen(strcat(AVLDir,fileName),'w');
fprintf(fid,'%s\n',Input.Name);
fprintf(fid,'# Mach\n%g\n',Input.Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',Input.Symmetry);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);
fprintf(fid,'SURFACE\n%s\n',Input.Wing.Name);
fprintf(fid,'# Nchord Cspace Nspan Sspace\n%i %i %i %i\n',...
Input.Surface.Nchord,Input.Surface.Cspace,...
Input.Surface.Nspan,Input.Surface.Sspace);
fprintf(fid,'ANGLE\n%g\n',Input.Wing.Orientation(2));
% fprintf(fid,'ANGLE\n%g\n',5);

   
%      if isfield(Input.Surface(i),'Component') && ~isempty(Input.Surface(i).Component)
%         fprintf(fid,'COMPONENT\n%g\n',Input.Surface(i).Component);
%      end
%      
%     if isfield(Input.Surface,'Yduplicate') && ~isempty(Input.Surface.Yduplicate)
%         fprintf(fid,'YDUPLICATE\n%g\n',Input.Surface.Yduplicate);
%     end
    
    for j = 1:length(Input.Wing.Sections)
        fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
        fprintf(fid,'%g %g %g %g %g\n',...
            Input.Wing.Sections(j).Position,...
            Input.Wing.Sections(j).Chord,...
            Input.Wing.Sections(j).Twist);
        %if isfield(Input.Section(j),'Claf') && ~isempty(Input.Section(j).Claf) %Length of CLa is equal to the length of Input.Surface.Section
            fprintf(fid,'CLAF\n%g\n',Claf(j));                                  %Note: The wing lift curve slope is used since the airfoils are                                             
                                                                                %implemented within the wing and we are interested in the wing lift.
      %end
        fprintf(fid,'AFILE\n%s_%s\n',obj.Data.FileId,Input.Wing.Sections(j).Name);
        fprintf(fid,'\n');
    end


fclose(fid);

end
function writeInput(obj,Input,fileName,CLa)
%WRITEINPUT writes AVL input file


Claf =CLa/(2*pi);
Claf = roundn(Claf,-3);

AVLDir = Input.AVLDir;                                  % Retrieve AVL directory path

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

end
function writeInput(obj,Input,AVLDir,fileName)
%WRITEINPUT writes AVL input file

fid = fopen(strcat(AVLDir,fileName),'w');
fprintf(fid,'%s\n',Input.Name);
fprintf(fid,'# Mach\n%g\n',Input.Mach);
fprintf(fid,'# IYsym IZsym Zsym\n%i %i %g\n',Input.Symmetry);
fprintf(fid,'# Sref Cref Bref\n%g %g %g\n',Input.Reference);
fprintf(fid,'# Xref Yref Zref\n%g %g %g\n\n',Input.GeoRef);
if size(Input.GeoRef,1) > 1
    warning('Change "RunMode" of AVL module input to "CG"!')
    keyboard
end

for i = 1:length(Input.Surface)
    fprintf(fid,'SURFACE\n%s\n',Input.Surface(i).Name);
    fprintf(fid,'# Nchord Cspace\n%i %i\n',...
        Input.Surface(i).Nchord,Input.Surface(i).Cspace);
    fprintf(fid,'ANGLE\n%g\n',Input.Surface(i).Angle);
%     fprintf(fid,'COMPONENT\n%i\n',Input.Surface(i).Component);
    if isfield(Input.Surface(i),'Yduplicate') && ~isempty(Input.Surface(i).Yduplicate)
        fprintf(fid,'YDUPLICATE\n%g\n',Input.Surface(i).Yduplicate);
    end
    
    for j = 1:length(Input.Surface(i).Section)
        if j ~= length(Input.Surface(i).Section)
            NspanLoc = round(Input.Surface(i).Nspan * ...
                norm(Input.Surface(i).Section(j+1).Position - Input.Surface(i).Section(j).Position)/...
                norm(Input.Surface(i).Section(end).Position - Input.Surface(i).Section(1).Position));
            if NspanLoc < 1
                NspanLoc = 1;
            end
            fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc Nspan Sspace\n');
            fprintf(fid,'%g %g %g %g %g %i %i\n',...
                Input.Surface(i).Section(j).Position,...
                Input.Surface(i).Section(j).Chord,...
                Input.Surface(i).Section(j).Ainc,...
                NspanLoc,Input.Surface(i).Sspace);
        else
            fprintf(fid,'SECTION\n# Xle Yle Zle Chord Ainc\n');
            fprintf(fid,'%g %g %g %g %g\n',...
                Input.Surface(i).Section(j).Position,...
                Input.Surface(i).Section(j).Chord,...
                Input.Surface(i).Section(j).Ainc);
        end
        if isfield(Input.Surface(i).Section(j),'Claf')
            fprintf(fid,'CLAF\n%g\n',Input.Surface(i).Section(j).Claf);
        end
        fprintf(fid,'AFILE\n%s_%s\n',obj.Data.FileId,Input.Surface(i).Section(j).Afile);
        if isfield(Input.Surface(i).Section(j),'Control') && ...
                ~isempty(Input.Surface(i).Section(j).Control)
            for k = 1:length(Input.Surface(i).Section(j).Control)
                fprintf(fid,'CONTROL\n%s %g %g %g %g %g %g\n',...
                    Input.Surface(i).Section(j).Control(k).Name{:},...
                    Input.Surface(i).Section(j).Control(k).Gain,...
                    Input.Surface(i).Section(j).Control(k).Xhinge,...
                    [0 0 0],...
                    Input.Surface(i).Section(j).Control(k).SgnDup);
            end
        end
        fprintf(fid,'\n');
    end
end

fclose(fid);

end

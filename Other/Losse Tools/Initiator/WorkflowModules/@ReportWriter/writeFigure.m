function writeFigure(obj,figureFile,caption,width)
%WRITEFIGURE Writes a figure in LaTeX
% Syntax: writeFigure(figureFile,caption,width [cm] ,height [cm])

fid = obj.FileHandle;
fprintf(fid,'\\begin{figure}[h]\n');
fprintf(fid,'\\centering\n');
fprintf(fid,'\\includegraphics[width=%gcm]{%s}\n',width,figureFile);
fprintf(fid,'\\caption{%s}\n',caption);
fprintf(fid,'\\end{figure}\n');

end


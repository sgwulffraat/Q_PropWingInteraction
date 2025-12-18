function writeTable(obj,table,caption)
%WRITETABLE writes a LaTeX table
% Layout:
% --------------------
%         Title         
% --------------------
%  Label  Value  Unit 
%  ....   ....   ...  
% --------------------

fid = obj.FileHandle;
NCols = size(table,2);

fprintf(fid,'\\begin{table}[htp!]\n');
fprintf(fid,'\\centering\n');
fprintf(fid,'\\caption{%s}\n',caption);
fprintf(fid,'\\begin{tabular}{l');
for j = 2:NCols-1
    fprintf(fid,'c');
end
fprintf(fid,'r}\n');
fprintf(fid,'\\hline\n');

for i = 1:size(table,1)
    if NCols == 3
        fprintf(fid,'%s & %s & %s \\\\\n',splitString(table{i,1}),num2str(table{i,2}),table{i,3});
    else
        fprintf(fid,'%s ',splitString(table{i,1}));
        for j = 2:NCols
            fprintf(fid,'& %s ',table{i,j});
        end
        fprintf(fid,'\\\\\n');
    end
end

fprintf(fid,'\\hline\n');
fprintf(fid,'\\end{tabular}\n');
fprintf(fid,'\\end{table}\n');

end


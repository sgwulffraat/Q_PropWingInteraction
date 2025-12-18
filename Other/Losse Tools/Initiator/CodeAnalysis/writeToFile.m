function writeToFile(resultStruct,type,fileName,path)
%WRITETOFILE

if nargin == 3
    path = '.';
    fid = fopen(fileName,'w');
    fprintf(fid,['Path, Filename, ' type '\n']);
    fclose(fid);
end

names = fieldnames(resultStruct);
for i = 1:length(names)
    if isstruct(resultStruct.(names{i}))
        writeToFile(resultStruct.(names{i}),type,fileName,strcat(path,filesep,names{i}));
    elseif iscell(resultStruct.(names{i}))
        fid = fopen(fileName,'a');
        cellContent = '';
        n = length(resultStruct.(names{i}));
        for j = 1:n
            if j < n
                cellContent = [cellContent resultStruct.(names{i}){j} ', '];
            else
                cellContent = [cellContent resultStruct.(names{i}){j}];
            end
        end
        fprintf(fid,'%s, %s, %s\n',path,names{i},cellContent);
        fclose(fid);
    end
end

end
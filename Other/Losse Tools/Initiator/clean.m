function clean
%CLEAN Removes input and settings XML files from root which are stored 
%in the CleanInputFiles and/or OldInputFiles subdirectories.

directories = {'InputFiles','OldInputFiles'};
for j = 1:length(directories);
    fileList = dir(directories{j});
    for i = 1:length(fileList)
        if ~fileList(i).isdir
            [~,~,extension] = fileparts(fileList(i).name);
            if strcmpi(extension,'.xml')
                warning('off','MATLAB:DELETE:FileNotFound');
                delete(fileList(i).name)
                warning('on','MATLAB:DELETE:FileNotFound');
            end
        end
    end
end

end
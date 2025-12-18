function [Results] = searchAllFiles(keyword,directory)
%SEARCHALLFILES

Results = struct;
currentContent = dir(directory);
for i = 1:length(currentContent)
    if currentContent(i).isdir && isempty(regexp(currentContent(i).name,'^\.', 'once'))
        Results.(removeSpaces(currentContent(i).name)) = searchAllFiles(keyword,[directory filesep currentContent(i).name]);
    else
        [~,name,ext] = fileparts(currentContent(i).name);
        if strcmp(ext,'.m')
            fileContent = fileread([directory filesep currentContent(i).name]);
            foundStrings = regexp(fileContent,['(?<=' keyword ')[\w''-]*'],'match');
            if ~isempty(foundStrings)
                foundStrings = regexprep(foundStrings,'[^\w]','');
                Results.(removeSpaces(name)) = foundStrings;
            end
        end
        
    end
end

end


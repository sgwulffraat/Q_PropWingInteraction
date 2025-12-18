%%% Lists all results files
function listFiles(obj)

list = dir(obj.ResultsDirectory);
regex = '\.mat$';

idx = [];

for i=1:length(list)
    % skip . and ..
    if length(list(i).name) < 4
        continue;
    end
    
    if regexp(list(i).name, regex)
        idx(end+1) = i;
    end
end

list = list(idx);
filenum = length(list);

if filenum == 0
    return;
end

for i=1:filenum
    obj.showMessage(sprintf('%-6.4s %s',sprintf('(%u)',i), list(i).name));
end



end
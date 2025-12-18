function addPlot(handle,plotName,moduleName)
%ADDPLOT Add plot to .plots directory
v = ver;
if any(strcmp('Parallel Computing Toolbox', {v.Name})) && ~isempty(getCurrentTask())
    return;
end

slash = filesep;
dirName = ['.plots' slash moduleName];
if ~exist(dirName,'dir');
    mkdir(dirName);
end

hgsave(handle,[dirName slash plotName]);

end


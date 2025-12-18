%%% Get all (analysis) module results
% c: controller object (optional)
function [results] = getAllModuleResults(obj,c)

if nargin <= 1
    c = obj.Controller;
end

results = struct;

types = {'SizingModules','AnalysisModules'};

for j=1:length(types)
    names = fieldnames(c.(types{j}));

    for i=1:length(names)
        results.(names{i}) = c.(types{j}).(names{i}).Results;
    end
end

end
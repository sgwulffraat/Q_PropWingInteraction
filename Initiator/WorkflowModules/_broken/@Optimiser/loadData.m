%%% Load results file
% fileName: results file name
function loadData(obj, fileName)

filePath = strcat(obj.ResultsDirectory,fileName);

if ~strcmpi(fileName(end-3:end),'.mat')
    filePath = strcat(fileName,'.mat');
end

if ~exist(filePath,'file')
    error('Optimiser:loadData','File ''%s'' not found',fileName); 
end

warning('off','all');
contents = load(filePath);

if isfield(contents,'problem')
    obj.showMessage('Loaded problem description');
    obj.Problem = mergeStructs(contents.problem,obj.Problem);
end

if isfield(contents,'options')
    obj.showMessage('Loaded options');
    obj.Options = mergeStructs(contents.options,obj.Options);
end                

if isfield(contents,'results')
    if isfield(contents.results,'Optimisation') && ~isempty(fieldnames(contents.results.Optimisation))
        
        % backwards compatibility
        if isfield(contents.results.Optimisation,'FunEvals')
            contents.results.Optimisation.ObjEvals = contents.results.Optimisation.FunEvals;
            contents.results.Optimisation = rmfield(contents.results.Optimisation,'FunEvals');
        end        
        
        obj.Results.Optimisation = contents.results.Optimisation;
       
       
        obj.showMessage('Loaded optimisation results');
    end

    if isfield(contents.results,'Sensitivity') && ~isempty(fieldnames(contents.results.Sensitivity))
        obj.Results.Sensitivity = contents.results.Sensitivity;
        obj.showMessage('Loaded sensitivity results');
    end
end

warning('on','all');

end 
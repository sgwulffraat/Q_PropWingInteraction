%%% Collect the results from each worker
% state: state info struct
% flag: status flag
function collectResults(obj,state,flag)

% create necessary fields
if ~isfield(obj.Results.Optimisation,'ObjEvals')
    obj.Results.Optimisation.ObjEvals = [];
end

if ~isfield(obj.Results.Optimisation,'ConEvals')
    obj.Results.Optimisation.ConEvals = [];
end

if ~isfield(obj.Results.Optimisation,'StateData')
    obj.Results.Optimisation.StateData = [];
end

objData = [];
conData = [];

if isfield(obj.Data,'Resume') && ~isempty(fieldnames(obj.Data.Resume))
    objData = obj.Data.Resume.ObjEvals;
    conData = obj.Data.Resume.ConEvals;
end

% use current directory to prevent loading similar named files on Matlab's search path
currDirFiles = dir(sprintf(obj.WorkerFileFormat,'*'));
currDirFiles = {currDirFiles(:).name}';

% import worker data
for i=1:length(obj.Data.WorkerFiles)
    if ismember(obj.Data.WorkerFiles{i},currDirFiles) && exist(obj.Data.WorkerFiles{i},'file')
        load(obj.Data.WorkerFiles{i},'workerData');
        
        objData = [objData workerData.ObjData];
        conData = [conData workerData.ConData];
    end
end

% sort data by time
if ~isempty(objData)
    [~,objSort] = sort([objData(:).Timestamp],'ascend');
    objData = objData(objSort);
end
obj.Results.Optimisation.ObjEvals = objData;

if ~isempty(conData)
    [~,conSort] = sort([conData(:).Timestamp],'ascend');
    conData = conData(conSort);
end
    obj.Results.Optimisation.ConEvals = conData;

% add state info
n = length(obj.Results.Optimisation.StateData) + 1;
obj.Results.Optimisation.StateData(n).State = state;
obj.Results.Optimisation.StateData(n).Flag  = flag;
obj.Results.Optimisation.StateData(n).NumObjEvals = length(obj.Results.Optimisation.ObjEvals);
obj.Results.Optimisation.StateData(n).NumConEvals = length(obj.Results.Optimisation.ConEvals);

end
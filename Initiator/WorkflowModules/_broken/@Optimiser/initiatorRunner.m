function [worker,data,state] = initiatorRunner(obj,x,type)

tid = tic;

if strcmp(type,'objective')
    key = 'ObjData';
elseif strcmp(type,'constraints')
    key = 'ConData';
else
    error('Internal error: unknown type');
end

% detect runtype: parallel or one-at-a-time
task = getCurrentTask();
state.Parallel = ~isempty(task) && obj.Data.UseParallel;

if ~state.Parallel
    state.TaskId = 1;
    worker = obj.Data.SingleWorker;
else
    state.TaskId = task.ID + 1;
    worker = obj.Data.ParallelWorker.Value;
end

% load worker data
workerFile = obj.Data.WorkerFiles{state.TaskId};
workerData = struct('ObjData',[],'ConData',[]);

if exist(workerFile,'file')
    load(workerFile);
end

n = length(workerData.(key)) + 1;

% check cache
cacheData = findCache(obj,unscalevar(obj,x),workerData);
state.Cached = ~isempty(fieldnames(cacheData));

if state.Cached
    if n == 1
        workerData.(key)    = cacheData;
    else
        workerData.(key)(n) = cacheData;
    end
else
    try 
        % do some calculations
        if worker.Aircraft.PreliminarySizingCompleted == 0
            worker.runAllModules('SizingModules');
        end

        % reset modules
        worker.resetAllModules('SizingModules');
        worker.resetAllModules('AnalysisModules');

        % assign design variables
        setDesignVars(obj,worker,unscalevar(obj,x));

        % run modules
        runModules(obj,worker);

        % obtain (primary) objective
        objValue = getObjValues(obj,worker,1);

        % obtain constraints
        [cin,ceq] = getConValues(obj,worker,x);

        % collect module results
        modules = getAllModuleResults(obj,worker);
    catch err
        % something went wrong
        disp(err.message);
        objValue = NaN;
        % generally, algorithms do not accept NaN, Inf or dimension
        % mismatch, so return some dummy constraint values
        cin = ones(size(obj.Results.Optimisation.Original.Constraints.Inequality)).*1E3;
        ceq = ones(size(obj.Results.Optimisation.Original.Constraints.Equality)).*1E3;
        modules  = struct;
        
        % reset wing-thrust loading inputs
        inp = worker.getModuleInput('WingThrustLoading');
        worker.removeModuleInput('WingThrustLoading');
        if isfield(inp,'WeightResults')
            worker.writeModuleInput('WingThrustLoading',struct('WeightResults',inp.WeightResults));
        end        
    end
    
    workerData.(key)(n).DesignVars = unscalevar(obj,x);
    workerData.(key)(n).ObjValue   = objValue;
    workerData.(key)(n).ConInEq    = cin;
    workerData.(key)(n).ConEq      = ceq;
    workerData.(key)(n).Modules    = modules;
end

workerData.(key)(n).Timestamp = now;
workerData.(key)(n).Time      = toc(tid);

% save results
save(workerFile,'workerData');

data = workerData.(key)(n);

end
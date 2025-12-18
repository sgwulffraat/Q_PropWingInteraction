%%% Sensitivity analysis routine
function sensitivity(obj)
tid = tic;

if ~isfield(obj.Options.General,'SensScaleFactor')
    obj.Options.General.SensScaleFactor = 1;
end

if obj.Options.General.SensScaleFactor < 1E-99 || obj.Options.General.SensScaleFactor > 1
    error('Optimiser:sensitvity','Options.General.SensScaleFactor must be between 1E-99 and 1');
end

% initialize problem setup
initProblem(obj);

% clear results
obj.Results.Sensitivity = struct('ObjValues',[],'DesignVars',[]);

% perform first run
try
    obj.Controller.resetAllModules('SizingModules');
    obj.Controller.resetAllModules('AnalysisModules');

    runModules(obj);
catch err
    obj.showMessage('Failed to perform initial run of the Initiator');
    rethrow(err);
end

createWorkers(obj,0);

elemEffects(obj,@(x)sensitivityCallback(obj,x));

% only reduce the selection if the number of variables exceeds the maximum
selected = find(obj.Problem.Selected~=0);
if length(selected) > obj.Options.General.MaxDesignVars
    ranks = obj.Results.Sensitivity.Ranks(1,:);
    sortedByRank = selected(ranks);

    obj.Problem.Selected = zeros(size(obj.Problem.Selected));
    obj.Problem.Selected(sortedByRank(1:obj.Options.General.MaxDesignVars)) = 1;
else
%     obj.Problem.Selected = [];
end

obj.showMessage(sprintf('Total time: %.2f minutes',toc(tid)/60));

end

%% Sensitivity analysis callback function
% x: (normalized) design vector
function [o] = sensitivityCallback(obj,x)

% stop WingThrustLoading from throwing errors continuously
% when the design point is infeasible
inp = obj.Data.SingleWorker.getModuleInput('WingThrustLoading');
obj.Data.SingleWorker.removeModuleInput('WingThrustLoading');
if isfield(inp,'WeightResults')
    obj.Data.SingleWorker.writeModuleInput('WingThrustLoading',struct('WeightResults',inp.WeightResults));
end

if obj.Data.SingleWorker.Aircraft.PreliminarySizingCompleted == 0
    obj.Data.SingleWorker.runAllModules('SizingModules');
end

% reset modules
obj.Data.SingleWorker.resetAllModules('SizingModules');
obj.Data.SingleWorker.resetAllModules('AnalysisModules');

% downscale factor
f = 1 - obj.Options.General.SensScaleFactor;

delta = obj.Data.Problem.UpperBound - obj.Data.Problem.LowerBound;

lb = obj.Data.Problem.LowerBound + delta*f/2;
ub = obj.Data.Problem.UpperBound - delta*f/2;

values = lb + x .* (ub - lb);

setDesignVars(obj,obj.Data.SingleWorker,values);

runModules(obj,obj.Data.SingleWorker);

o = getObjValues(obj,obj.Data.SingleWorker);

obj.Results.Sensitivity.ObjValues(end+1,:)  = o;
obj.Results.Sensitivity.DesignVars(end+1,:) = values;

end
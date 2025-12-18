%%% Hybrid algorithm
function hybridAlgorithm(obj)

hybridOptions = mergeStructs(obj.Options.Hybrid, obj.Options.Gradient);
hybridOptions = mergeStructs(hybridOptions, optimset(@fmincon));
hybridOptions.OutputFcn   = @(x,optimValues,state)outputfcn(obj,x,optimValues,state);
hybridOptions.UseParallel = 'never';

obj.Options.Genetic.HybridFcn = {@fmincon hybridOptions};

obj.geneticAlgorithm();

end

%% Hybrid (gradient) output function
% x: The point Computed by the algorithm at the current iteration
% optimValues: Structure containing data from the current iteration
% state:       The current state of the algorithm ('init', 'interrupt', 'iter', or 'done')
function stop = outputfcn(obj,x,optimValues,state)
stop = false;

t = toc(obj.Data.StartTimeId);
n = optimValues.iteration ; % 0=init, >0=iter
obj.Data.Iteration = n + 1;

if ~obj.Data.HasInit && strcmp(state, 'init')
    obj.Data.HasInit = true;
end

collectResults(obj, optimValues, state);

if obj.Debug
    obj.showMessage(sprintf('Hybrid outputfcn | State: %s | Fun evals: %u | Runtime: %.1f/%.0fseconds',...
        state,length(obj.Results.Optimisation.ObjEvals),t,obj.Options.General.MaxTime));
end

% time constraint (fmincon itself does not support it)
if t >= obj.Options.General.MaxTime
   stop = true;
end

% other stopping conditions
if obj.Data.Stop
    stop = true;
    return;
end

end
%%% Genetic algorithm 
function geneticAlgorithm(obj)

% remove hybrid function when running genetic only
if strcmpi(obj.Data.Algorithm,'Genetic') && isfield(obj.Options.Genetic,'HybridFcn')
    obj.Options.Genetic.HybridFcn = [];
end

% set up problem struct
problem.solver     = 'ga';
problem.options    = mergeStructs(obj.Options.Genetic, gaoptimset());
problem.fitnessfcn = @(x)calcObjective(obj,x);
problem.nonlcon    = @(x)calcConstraints(obj,x);
problem.nvars      = length(obj.Data.Problem.AssignFcn);
problem.lb         = obj.Data.Problem.ScaledLB;
problem.ub         = obj.Data.Problem.ScaledUB;
problem.options.OutputFcns = @(options,state,flag)outputfcn(obj,options,state,flag);

% Use ga's support for a time limit
if isfield(obj.Options.General,'MaxTime')
	problem.options.TimeLimit = obj.Options.General.MaxTime;
end

% start algorithm
[x,fval,exitflag,output,population,scores] = ga(problem);

obj.Results.Optimisation.Final.DesignVars     = x;
obj.Results.Optimisation.Final.ObjValue       = fval;
obj.Results.Optimisation.Algorithm.Name       = 'genetic';
obj.Results.Optimisation.Algorithm.Exitflag   = exitflag;
obj.Results.Optimisation.Algorithm.Output     = output;
obj.Results.Optimisation.Algorithm.Population = population;
obj.Results.Optimisation.Algorithm.Scores     = scores;

end

%% Genetic output function
% options:    Genetic algorithm options
% state:      Structure containing state data from the current iteration
% flag:       The current state of the algorithm ('init', 'interrupt', 'iter', or 'done')
% optchanged: Indicate if options have changed 
function [state,options,optchanged] = outputfcn(obj,options,state,flag)
% output function never runs in parallel
optchanged = false;

t = toc(obj.Data.StartTimeId);
n = state.Generation; % 0=init, >0=iter
obj.Data.Iteration = n + 1;

if ~obj.Data.HasInit && strcmp(flag, 'init')
    obj.Data.HasInit = true;
end

% time limit
if t >= obj.Options.General.MaxTime
   state.StopFlag = '1';
end

collectResults(obj, state, flag);

if obj.Debug
    obj.showMessage(sprintf('Genetic outputfcn | State: %s | Fun evals: %u | Runtime: %.1f/%.0f seconds',...
        flag,length(obj.Results.Optimisation.ObjEvals),t,obj.Options.General.MaxTime));
end

% other stopping conditions
if obj.Data.Stop
    state.StopFlag = '1';
    return;
end

end
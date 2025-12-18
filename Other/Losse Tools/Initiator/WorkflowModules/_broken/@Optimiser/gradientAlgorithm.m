%%% Gradient algorithm
function gradientAlgorithm(obj)

% set up problem struct
problem.solver    = 'fmincon';
problem.options   = mergeStructs(obj.Options.Gradient, optimset(@fmincon));
problem.objective = @(x)calcObjective(obj,x);
problem.nonlcon   = @(x)calcConstraints(obj,x);
problem.x0        = obj.Data.Problem.ScaledStart;
problem.lb        = obj.Data.Problem.ScaledLB;
problem.ub        = obj.Data.Problem.ScaledUB;
problem.options.OutputFcn = @(x,optimValues,state)outputfcn(obj,x,optimValues,state);

% start algorithm
[x,fval,exitflag,output,lambda,grad,hessian] = fmincon(problem);

obj.Results.Optimisation.Final.DesignVars   = x;
obj.Results.Optimisation.Final.ObjValue     = fval;
obj.Results.Optimisation.Algorithm.Name     = 'gradient';
obj.Results.Optimisation.Algorithm.Exitflag = exitflag;
obj.Results.Optimisation.Algorithm.Output   = output;
obj.Results.Optimisation.Algorithm.Lambda   = lambda;
obj.Results.Optimisation.Algorithm.Grad     = grad;
obj.Results.Optimisation.Algorithm.Hessian  = hessian;

end

%% Gradient output function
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

collectResults(obj,optimValues,state);

if obj.Debug
    obj.showMessage(sprintf('Gradient outputfcn | State: %s | Fun evals: %u | Runtime: %.1f/%.0fseconds',...
        state,length(obj.Results.Optimisation.ObjEvals),t,obj.Options.General.MaxTime));
end

% time constraint
if t >= obj.Options.General.MaxTime
   stop = true;
end

% other stopping conditions
if obj.Data.Stop
    stop = true;
    return;
end

end
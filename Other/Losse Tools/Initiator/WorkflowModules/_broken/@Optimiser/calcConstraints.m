%%% Calculates the constraints
% x: design vector
% c: inequality constraints
% ceq: equality constraints
function [c,ceq] = calcConstraints(obj,x)

close all; % avoid having loads of figures

if isempty(obj.Problem.ConFcn)
    c   = [];
    ceq = [];
    return;
end

[worker,data,state] = initiatorRunner(obj,x,'constraints');

c   = data.ConInEq;
ceq = data.ConEq;

if obj.Debug
    obj.showMessage(sprintf('Constraints @ worker %u | x=[%s] | c=[%s] | ceq=[%s] (parallel=%u,cached=%u)',...
        state.TaskId,num2str(unscalevar(obj,x),'%.4f '),num2str(c,'%.4g '),num2str(ceq,'%.4g '),state.Parallel,state.Cached));
end

end
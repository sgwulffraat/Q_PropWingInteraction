%%% Calculates the objective function
% x: design vector
% o: objective value
function o = calcObjective(obj,x)

close all; % avoid having loads of figures

[worker,data,state] = initiatorRunner(obj,x,'objective');

o = data.ObjValue * obj.Data.Problem.ObjScaling{1};

if obj.Debug
    obj.showMessage(sprintf('Objective @ worker %u | x=[%s] | o=%.5f (parallel=%u,cached=%u)',...
        state.TaskId,num2str(unscalevar(obj,x),'%.4f '),data.ObjValue,state.Parallel,state.Cached));
end

end
function addConstraint(obj,c)

fields = {'label','function'};

% check mandatory fields
if sum(ismember(fieldnames(c),fields)) ~= length(fields)
    warning('Optimiser:loadProblem','Fields missing for constraint');
    return;
end

obj.Problem.ConFcn{end+1} = c.function;
obj.Problem.Labels.Constraints{end+1} = c.label;

end
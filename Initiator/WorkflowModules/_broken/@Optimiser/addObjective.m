function addObjective(obj,o)

fields = {'module','label','value'};

% check mandatory fields
ftest = ismember(fields,fieldnames(o));
if sum(ismember(fieldnames(o),fields)) ~= length(fields)
    field = find(ftest<1);
    warning('Optimiser:loadProblem','Missing field ''%s'' for objective',fields{field(1)});
    return;
end

if ~isfield(obj.Modules,o.module)
    warning('Optimiser:loadProblem','Unknown module ''%s'' for objective',o.module);
    return;
end

match = regexp(o.value,'(\-)?\s*([\w\.\(\)])+','tokens');
if isempty(match)
    warning('Optimiser:loadProblem','Missing value for objective');
    return;
end

scaling = 1;
if isfield(o,'scaling') && ~isempty(o.scaling)
    scaling = o.scaling;
end

obj.Problem.ObjFcn{end+1} = strcat(match{1}{1},'m.',o.module,'.Results.',match{1}{2});
obj.Problem.ObjScaling{end+1} = scaling;
obj.Problem.Labels.Objectives{end+1} = o.label;

end
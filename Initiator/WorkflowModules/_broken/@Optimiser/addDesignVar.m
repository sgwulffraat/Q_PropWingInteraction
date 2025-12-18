function addDesignVar(obj,v)

fields = {'label','value','upperBound','lowerBound'};

% check mandatory fields
ftest = ismember(fields,fieldnames(v));
if sum(ftest) ~= length(fields)
    field = find(ftest<1);
    warning('Optimiser:loadProblem','Missing field ''%s'' for design variable',fields{field(1)});
    return;
end

if isfield(v,'type') && ~isempty(v.type)
    if ~strcmp(v.type,'ConfigurationParameter')
        warning('Optimiser:loadProblem','Unknown type ''%s'' for design variable ''%s''',v.type,v.label);
        return;
    end

    fcn = strcat('a.ConfigurationParameters.',v.value,' = x');
elseif isfield(v,'module') && ~isempty(v.module)
    if ~isfield(obj.Modules,v.module)
        warning('Optimiser:loadProblem','Unknown module ''%s'' for design variable ''%s''',v.module,v.label);
        return;
    end

    fcn = strcat('c.writeModuleInput(''',v.module,''',struct(''',v.value,''',x))')';
elseif isfield(v,'function') && v.function
    fcn = v.value;
else
    warning('Optimiser:loadProblem','Missing type or module field for design variable ''%s''',v.label);
    return;
end

obj.Problem.Labels.DesignVars{end+1} = v.label;
obj.Problem.AssignFcn{end+1}  = fcn;
obj.Problem.LowerBound(end+1) = v.lowerBound;
obj.Problem.UpperBound(end+1) = v.upperBound;

if isfield(v,'start') && ~isempty(v.start)
    obj.Problem.Start(end+1) = v.start;
else
    obj.Problem.Start(end+1) = v.lowerBound  + (v.upperBound - v.lowerBound)/2;
end

if isfield(v,'selected') && ~isempty(v.selected)
    obj.Problem.Selected(end+1) = v.selected ~= 0;
else
    obj.Problem.Selected(end+1) = 1;
end

scaling = 'auto';
if isfield(v,'scaling') && ~isempty(v.scaling)
    scaling = v.scaling;
end

obj.Problem.DesignVarScaling{end+1} = scaling;

end
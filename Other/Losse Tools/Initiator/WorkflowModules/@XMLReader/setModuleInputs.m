function setModuleInputs(obj,Initiator)

% Check if any module inputs are listed
if ~isfield(Initiator,'moduleInputs')
    return
end

ModuleInputs = Initiator.moduleInputs.input;

% Enforce a cell array
if ~iscell(ModuleInputs)
    obj.ModuleInputs = {ModuleInputs};
else
    obj.ModuleInputs = ModuleInputs;
end

% Write module inputs to each module
for i = 1:length(obj.ModuleInputs)
    MI = obj.ModuleInputs{i};
    if isfield(MI, 'attributes')
        module = MI.attributes.module;
        MI = rmfield(MI,'attributes');
    elseif isfield(MI, 'module')
        module = MI.module;
        MI = rmfield(MI, 'module');
    end
    obj.Controller.writeModuleInput(module,MI);
end


end
function resetAllModules(obj,moduleType)
%RESETALLMODULES Resets all modules of a sepecified type

% Check if its a valid module type
if ~ismember(moduleType,obj.ModuleTypes)
    errorString = sprintf('Unkown module type!\nModuleTypes: \nSizingModules\nAnalysisModules\nDesignModules\nWorkflowModules');
    error(errorString); %#ok<SPERR>
end

% Reset modules
moduleNames = fieldnames(obj.(moduleType));
for i = 1:length(moduleNames)
    obj.(moduleType).(moduleNames{i}).reset;
end
end


function runAllModules(obj,moduleType)
%RUNALLMODULES Runs all modules of a specified type

% Check if its a valid module type
if ~ismember(moduleType,obj.ModuleTypes)
    errorString = sprintf('Unkown module type!\nModuleTypes: \nSizingModules\nAnalysisModules\nDesignModules\nWorkflowModules');
    error(errorString); %#ok<SPERR>
end

% Run modules
moduleNames = fieldnames(obj.(moduleType));
for i = 1:length(moduleNames)
    obj.runModule(moduleNames{i});
end


end


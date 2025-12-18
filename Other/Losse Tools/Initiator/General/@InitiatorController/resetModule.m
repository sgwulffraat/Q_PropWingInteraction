function resetModule(obj,module)
%RESETMODULE Resets a module and all modules which depend on it

% reset the module
ModuleHandle = obj.getModuleHandle(module);
ModuleHandle.reset;

% check for modules which depend on the module
% ommit DesignModules, these need to be resetted individual
moduleTypes = obj.ModuleTypes(~ismember(obj.ModuleTypes,'DesignModules'));

% if a initial design is changed, reset all design & analysis modules
if isa(ModuleHandle,'SizingModule')
    obj.resetAllModules('AnalysisModules');
    obj.resetAllModules('DesignModules');
end

% Reset all modules which depend on current module
for i = 1:length(moduleTypes)
    moduleNames = fieldnames(obj.(moduleTypes{i}));
    for j = 1:length(moduleNames)
        if ismember(module,...
                obj.(moduleTypes{i}).(moduleNames{j}).Dependencies)
            obj.resetModule(moduleNames{j});
        end
    end
end

end


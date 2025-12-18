function [ModuleHandle] = getModuleHandle(obj,module)
%GETMODULEHANDLE Returns a handle to the module

% Get all module names
for i = 1:length(obj.ModuleTypes)
    moduleNames = fieldnames(obj.(obj.ModuleTypes{i}));
    if ismember(module,moduleNames)
        ModuleHandle = obj.(obj.ModuleTypes{i}).(module);
        return
    end
end

error(['Module ' module ' not available in the Initiator!']);

end



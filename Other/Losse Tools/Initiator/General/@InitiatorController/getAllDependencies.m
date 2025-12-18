function dependencies = getAllDependencies(obj,module)
%GETALLDEPENDENCIES Gets recursively all dependecies from a module

moduleHandle = obj.getModuleHandle(module);
dependencies = moduleHandle.Dependencies;
dependencyCount = length(dependencies);
if ~iscell(dependencies) && ~isempty(dependencies)
    dependencies = {dependencies};
end

for i = 1:dependencyCount
    dependencies = [dependencies obj.getAllDependencies(dependencies{i})];
end

dependencies = unique(dependencies);

end


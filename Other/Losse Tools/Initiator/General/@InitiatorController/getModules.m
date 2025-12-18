function moduleStruct = getModules(obj,moduleType,moduleXMLfile)
%GETMODULES Gets all modules of a specified type from modules.xml and
%cleate class instances

moduleFile = fullfile('Settings',moduleXMLfile);

h = tixiOpenDocument(moduleFile);

% Get number of modules
moduleCount = tixiGetNamedChildrenCount(h,['/modules/' moduleType],'module');
moduleStruct = struct;

for i = 1:moduleCount
    % Get module name
    if tixiCheckElement(h,['/modules/' moduleType '/module[' num2str(i) ']/name'])
        moduleName = tixiGetTextElement(h,['/modules/' moduleType '/module[' num2str(i) ']/name']);
    else
        error(['Invalid module definition ' num2str(i) ': no name']);
    end
    % Get dependencies
    dependencyCount = tixiGetNamedChildrenCount(h,['/modules/' moduleType '/module[' num2str(i) ']'],'dependency');
    if dependencyCount > 0
        dependencies = cell(1,dependencyCount);
        for j = 1:dependencyCount
            dependencies{j} = tixiGetTextElement(h,['/modules/' moduleType '/module[' num2str(i) ...
                ']/dependency[' num2str(j) ']']);
        end
    end
    
    % If module is known class, create an instance and add it to the struct
    if exist(moduleName,'class')
        eval(strcat('moduleStruct.', moduleName,'=', moduleName,'(obj);'));
        if dependencyCount > 0
            moduleStruct.(moduleName).Dependencies = dependencies;
        end
    else
        error(['Module: ' moduleName ' defined in modules.xml does not exist!']);
    end
end
end


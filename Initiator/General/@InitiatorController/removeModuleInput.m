function removeModuleInput(obj,module)
%REMOVEMODULEINPUT Removes a module input from the XML file

if isfield(obj.Inputs,module)
    obj.Inputs = rmfield(obj.Inputs,module);
    % Remove input from module
    mh = obj.getModuleHandle(module);
    mh.ModuleInput = struct;
end

% restore from input file
xmlReader = obj.getModuleHandle('XMLReader');
moduleInputs = xmlReader.ModuleInputs;

for idx = 1:length(moduleInputs)
    if isfield(moduleInputs{idx}, 'attributes')
        moduleName = moduleInputs{idx}.attributes.module;
        moduleInputs{idx} = rmfield(moduleInputs{idx},'attributes');
    elseif isfield(moduleInputs{idx}, 'module')
        moduleName = moduleInputs{idx}.module;
        moduleInputs{idx} = rmfield(moduleInputs{idx}, 'module');
    end
    
    if strcmpi(module, moduleName)
        obj.writeModuleInput(module,moduleInputs{idx});
        break
    end
end

if obj.WriteIntermediateData
    
    h = tixiOpenDocument(obj.XMLFile);
    if tixiCheckElement(h,'//moduleInputs')
        n = tixiGetNamedChildrenCount(h,'//moduleInputs','input');
        for i = 1:n
            xpath = ['//moduleInputs/input[' num2str(i) ']'];
            if tixiCheckElement(h,xpath) && ...
                    strcmp(tixiGetTextAttribute(h,xpath,'module'),module)
                tixiRemoveElement(h,xpath);
                break
            end
        end
        tixiSaveDocument(h,obj.XMLFile);
    end
    tixiCloseDocument(h);
end

end


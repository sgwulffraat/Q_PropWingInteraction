function writeModuleInput(obj,module,input)
%WRITEMODULEINPUT Writes module input to XML

if isempty(input)
    return
end

% get exisiting input
oldInput = obj.getModuleInput(module);

% merge inputs, preference is given to new input
input = mergeStructs(input,oldInput);

% Write input to Controller
obj.Inputs.(module) = input;

% Write input to module
mh = obj.getModuleHandle(module);
mh.ModuleInput = input;

if obj.WriteIntermediateData

    h = tixiOpenDocument(obj.XMLFile);
    if ~tixiCheckElement(h,'//moduleInputs')
        tixiCreateElement(h,'/initiator','moduleInputs');
    end
    
    % Delete existing input
    n = tixiGetNamedChildrenCount(h,'//moduleInputs','input') + 1;
    for i = 1:n
        xpath = ['//moduleInputs/input[' num2str(i) ']'];
        if tixiCheckElement(h,xpath) && ...
                strcmp(tixiGetTextAttribute(h,xpath,'module'),module)
            tixiRemoveElement(h,xpath);
            n = n - 1;
            break
        end
    end
    tixiCreateElementAtIndex(h,'//moduleInputs','input',n);
    xpath = ['//moduleInputs/input[' num2str(n) ']'];
    XMLWriter.fromStruct(h,xpath,input);
    tixiAddTextAttribute(h,xpath,'module',module);
    
    tixiSaveDocument(h,obj.XMLFile);
    tixiCloseDocument(h);
end

end
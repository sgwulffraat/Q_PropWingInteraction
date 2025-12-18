function [input] = getModuleInput(obj,module)
%GETMODULEINPUT Gets module input from XML file

if isfield(obj.Inputs, module)
    input = obj.Inputs.(module);
    
elseif obj.WriteIntermediateData
    h = tixiOpenDocument(obj.XMLFile);

    input = struct;

    % Check if XML file contains results
    if tixiCheckElement(h,'//moduleInputs')
        N = tixiGetNamedChildrenCount(h,'/initiator/moduleInputs','input');
        % See if results for the specified module are available
        for i = 1:N
            moduleInputXPath = ['//moduleInputs/input[' num2str(i) ']'];
            moduleName = tixiGetTextAttribute(h,moduleInputXPath,'module');
            if strcmpi(moduleName,module)
                % use XMLReader.toStruct to get data
                input = XMLReader.toStruct(h,moduleInputXPath);
                break
            end
        end
    end
else
    input = struct();
end

end
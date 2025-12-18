function [result] = getModuleResults(obj,module)
%GETMODULERESULT Gets module results from XML file

if isfield(obj.Results, module)
    result = obj.Results.(module);
    
elseif obj.WriteIntermediateData
    h = tixiOpenDocument(obj.XMLFile);

    result = struct;

    % Check if XML file contains results
    if ~tixiCheckElement(h,'//moduleResults')
        return
    end

    % See if results for the specified module are available
    N = tixiGetNamedChildrenCount(h,'//moduleResults','result');

    for i = 1:N
        % Get module attribute
        moduleResultXPath = ['//moduleResults/result[' num2str(i) ']'];
        moduleName = tixiGetTextAttribute(h,moduleResultXPath,'module');
        if strcmpi(moduleName,module)
            % Use XMLReader.toStruct and return
            result = XMLReader.toStruct(h,moduleResultXPath);
            return
        end
    end
else
    result = struct;
end



end


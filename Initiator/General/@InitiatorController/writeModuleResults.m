function writeModuleResults(obj,module)
%WRITEMODULERESULT Writes module result to XML

ModuleHandle = obj.getModuleHandle(module);

if ~ModuleHandle.Completed
    obj.runModule(module);
end

if isempty(ModuleHandle.Results)
    return
end

obj.Results.(module) = ModuleHandle.Results;
    
if obj.WriteIntermediateData  
    h = tixiOpenDocument(obj.XMLFile);
    
    % Create moduleResults element, if not yet present
    if ~tixiCheckElement(h,'/initiator/moduleResults')
        tixiCreateElement(h,'/initiator','moduleResults')
    end
    
    % Check if the module already has results in the XML file and remove
    resultCount = tixiGetNamedChildrenCount(h,'/initiator/moduleResults','result');
    removed = false;
    
    for i = 1:resultCount
        moduleName = tixiGetTextAttribute(h,['/initiator/moduleResults/result[' num2str(i) ...
            ']'],'module');
        if strcmpi(moduleName,module)
            tixiRemoveElement(h,['/initiator/moduleResults/result[' num2str(i) ']']);
            removed = true;
            break
        end
    end
    
    % Create new element
    if removed
        ind = resultCount;
    else
        ind = resultCount + 1;
    end
    
    tixiCreateElementAtIndex(h,'/initiator/moduleResults','result',ind);
    resultsXPath = ['/initiator/moduleResults/result[' num2str(ind) ']'];
    
    % Add module name as attribute
    tixiAddTextAttribute(h,resultsXPath,'module',module);
    
    % Write results
    XMLWriter.fromStruct(h,resultsXPath,ModuleHandle.Results,true);
    
    % Save & Close
    tixiSaveDocument(h,obj.XMLFile);
    tixiCloseDocument(h);
end
end


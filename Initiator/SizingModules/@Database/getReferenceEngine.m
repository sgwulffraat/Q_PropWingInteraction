function [result] = getReferenceEngine(obj,var)
%GETREFERENCEENGINE gets reference from XMLfile or database

% Check if no reference aircraft are defined in XML
h = tixiOpenDocument(obj.Controller.XMLFile);
if tixiCheckElement(h,'/initiator/referenceData')
    % Get data from XML File
    N = tixiGetNamedChildrenCount(h,'/initiator/referenceData','engine');
    result = zeros(1,N);
    for i = 1:N
        if tixiCheckElement(h,['/initiator/referenceData/engine[' ...
                num2str(i) ']/' var]);
            result(i) = tixiGetDoubleElement(h,['/initiator/referenceData/engine[' ...
                num2str(i) ']/' var]);
        end
    end
    % remove zero values
    result = result(result~=0);
else
    % Get data from database
    if ~obj.Completed
        obj.run;
    end
    result = arrayfun(@(x) x.(var), obj.EngineData);
end


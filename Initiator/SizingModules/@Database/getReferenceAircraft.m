function [result] = getReferenceAircraft(obj,var)
%GETREFERENCEAIRCRAFT gets reference from XMLfile or database

% Check if no reference aircraft are defined in XML
h = tixiOpenDocument(obj.Controller.XMLFile);
if tixiCheckElement(h,'/initiator/referenceData')
    % Get data from XML File
    N = tixiGetNamedChildrenCount(h,'/initiator/referenceData','aircraft');
    result = zeros(1,N);
    for i = 1:N
        if tixiCheckElement(h,['/initiator/referenceData/aircraft[' ...
                num2str(i) ']/' var]);
            result(i) = tixiGetDoubleElement(h,['/initiator/referenceData/aircraft[' ...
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
    % get variable from all reference aircraft
    if ischar(obj.AircraftData(1).(var))
        result = arrayfun(@(x) x.(var), obj.AircraftData,'UniformOutput',false);
    else
        result = arrayfun(@(x) x.(var), obj.AircraftData);
        % Remove NaNs
%         result = result(~isnan(result));
    end
end


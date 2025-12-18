function result = toStruct(h,xpath)
% TOSTRUCT Reads data from XML format to a MATLAB structure.
% This function goes through the XML formatted structure of an opened XML 
% file 'h' and stores the data found in a similar MATLAB structure.

result = struct;

N = tixiGetNumberOfChilds(h,xpath);
childCount = struct;
for i = 1:N
    % Get element name
    name = tixiGetChildNodeName(h,xpath,i);
    if isempty(name) || any(strcmpi(name,{'#comment','#text'}))
        % Skip element if its empty or a comment
        continue
    end
    
    fName = matlab.lang.makeValidName(name);
    % Add element to counter
    if isfield(childCount,fName)
        childCount.(fName) = childCount.(fName) + 1;
    else
        childCount.(fName) = 1;
    end
    
    % Create XPath to element
    elementXPath = [xpath '/' name '[' num2str(childCount.(fName)) ']'];
    if ~tixiCheckElement(h,elementXPath)
        % Skip element if it is not readable
        continue
    end
    
    % Determine type of element
    if tixiGetNumberOfChilds(h,elementXPath) && ~strcmp(tixiGetChildNodeName(h,elementXPath,1),'#text')
        % Check if it's a matrix
        if strcmp(tixiGetChildNodeName(h,elementXPath,1),'r') && ...
                ~isempty(tixiGetChildNodeName(h,[elementXPath '/r[1]'],1)) && ...
                strcmp(tixiGetChildNodeName(h,[elementXPath '/r[1]'],1),'c')
            [m,n] = tixiGetMatrixSize(h,elementXPath);
            fieldValue = tixiGetFloatMatrix(h,elementXPath,m,n);
        else
            % If it's a different structure, call this function again recusively
            fieldValue = XMLReader.toStruct(h,elementXPath);
        end
    elseif tixiCheckAttribute(h,elementXPath,'mapType')
        % Read mapType
        mapType = tixiGetTextAttribute(h,elementXPath,'mapType');
        if strcmp(mapType,'vector')
            % read vector
            n = tixiGetVectorSize(h,elementXPath);
            fieldValue = tixiGetFloatVector(h,elementXPath,n);
        else
            warning(['Unkown mapType for element: ' name]);
        end
    else
        value = tixiGetTextElement(h,elementXPath);
        % check if it's a comma-sepparated list and save as a cell
        ind = [0 strfind(value,',') length(value)+1];
        n = length(ind)-1;
        if n > 1 && ...
            isempty(regexp(xpath,'/Problem\[\d\]/(Objectives|DesignVars)\[\d\]','once')) % ignoring comma's in optimiser input
            resultCell = cell(1,n);
            for j = 1:n
                listItem = value(ind(j)+1:ind(j+1)-1);
                % try to convert string to a double
                itemDouble = str2double(listItem);
                if ~isnan(itemDouble)
                    resultCell{j} = itemDouble;
                else
                    resultCell{j} = strtrim(listItem);
                end
            end
            fieldValue = resultCell;
        else
            % try to convert string to a double
            resultDouble = str2double(value);
            if ~isnan(resultDouble)
                fieldValue = resultDouble;
            % Check for boolean value
            elseif strcmpi(value,'true')
                fieldValue = true;
            elseif strcmpi(value,'false')
                fieldValue = false;
            elseif strcmpi(value,'nan')
                fieldValue = nan;
            % Check for empty string (usable characters in ASCII table start at 32 (=space))
            elseif ~all(double(value) >= 32)
                fieldValue = [];
            else
                fieldValue = value;
            end
        end
    end
    
    % Check if element has attributes and add these attributes.
    nA = tixiGetNumberOfAttributes(h,elementXPath);
    if nA && (isstruct(fieldValue) || isempty(fieldValue))
        attributes = struct();
        for j=1:nA
            Label = tixiGetAttributeName(h,elementXPath,j);
            String = tixiGetTextAttribute(h,elementXPath,Label);
            attributes.(matlab.lang.makeValidName(Label)) = String;
        end
        fieldValue.attributes = attributes;
    end
    
    % Write fieldValue to the result struct
    if isempty(fieldValue) || (isstruct(fieldValue) && isempty(fieldnames(fieldValue)))
        % Dont write empty structs
        continue
    end
    % Check number of identically named children
    n = tixiGetNamedChildrenCount(h,xpath,name);
    if n == 1
        result.(name) = fieldValue;
    else
        % if multiple element of same name exist, store in a cell array
        if isfield(result,name)
            l = length(result.(name));
        else
            l = 0;
        end
        result.(name){l+1} = fieldValue;
    end
end

end


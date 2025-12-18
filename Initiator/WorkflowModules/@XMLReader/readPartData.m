function readPartData(obj,InitiatorPart,XMLPart)
%READPARTDATA Reads part data from XML

% XMLPart is a structure with fields. Each field is a property or a 
% sub-component of the InitiatorPart. Properties are written into 
% the InitiatorPart if they match the class property names. Sub-components
% are created. 
% Recursion of this function is utilized to step through the XML file!

fields = fieldnames(XMLPart);
% Loop over the fields of the XML part
for i = 1:length(fields)
    field = fields{i};
    data = XMLPart.(field);    
        
    if iscell(data)
        % For cell arrays, check whether a cell is a struct (component) or
        % data array
        if isstruct(data{1})
            % Cell array of structs, so read each cell individually by 
            % placing the struct in a temporary struct and passing it on.
            for j = 1:length(data)
                TempXMLPart = struct(); % Clear temporary struct if exists
                TempXMLPart.(field) = data{j};
                % Process temporary struct recursively:
                obj.readPartData(InitiatorPart,TempXMLPart)
            end
            continue % Skip the write-to-part step and go to next field
        end
    elseif isstruct(data)
        % Check whether this field represents a component. 
        % If so, the component is of class 'field'.
        
        if (isfield(data,'attributes') && isfield(data.attributes,'name')) || ...
                isfield(data, 'name')
            if isfield(data, 'name')
                data.attributes.name = data.name;
            end
            if isfield(data, 'type')
                data.attributes.type = data.type;
            end
            % Create new component
            NewPart = obj.makePart(field,data.attributes,InitiatorPart);
            % Read out the remainder of the struct into new Part
            remove_fields = {'attributes', 'type', 'name'};
            for k=1:length(remove_fields)
                if isfield(data, remove_fields{k})
                    data = rmfield(data, remove_fields{k});
                end
            end

            %%%%%% Cabin exception (old code, should be fixed)
            % Also in makePart, bottom check about Parent
            if strcmpi(field,'cabin')
                CabinException(NewPart,data);
                continue
            end
            %%%%%%
        
            % handle boxwing front- and rearwing
%             if strcmpi(field,'BoxWing')
%                 obj.setPartData(ThePart.FrontWing,partData.frontWing);
%                 obj.setPartData(ThePart.RearWing,partData.rearWing);
%                 partData = rmfield(partData,{'frontWing','rearWing'});
%             end
%             
            obj.readPartData(NewPart,data);
        else
            % Field is not a component, just part properties.
            % Therefore, read out the entire struct using recursion:
            obj.readPartData(InitiatorPart,data);
        end            
    end
    
    % Write to part step:
    if ~isstruct(data) 
        % The field is a property, with data being the value of the property:
        field(1) = upper(field(1));     % Change fieldname to start with Uppercase
        InitiatorPart.(field) = data;
    end
end

end

function CabinException(Cabin,data)
Cabin.ClassDistribution = data.classDistribution;
if iscell(data.class)
    for i = 1:length(data.class)
        classData{i} = data.class{i};
    end
else
    classData = data.class;
end
if iscell(classData)
    for j = 1:length(classData)
        Cabin.Classes.(classData{j}.name) = struct;
        Cabin.Classes.(classData{j}.name).seatingArr = classData{j}.seatingArr;
        Cabin.Classes.(classData{j}.name).seatingDim = classData{j}.seatingDim;
    end
else
    Cabin.Classes.(classData.name) = struct;
    Cabin.Classes.(classData.name).seatingArr = classData.seatingArr;
    Cabin.Classes.(classData.name).seatingDim = classData.seatingDim;
end
end
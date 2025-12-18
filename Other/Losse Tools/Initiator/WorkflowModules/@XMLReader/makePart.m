function Part = makePart(obj,ClassType,Attributes,Parent)
% Creates object for Part of class Type and place it under its Parent

name = Attributes.name;
if isfield(Attributes,'type')
    type = Attributes.type;
end

% Create objects per type of class
switch lower(ClassType)
    case 'fuselage'
        if strcmpi(type,'MultiBubble')
            Part = MultiBubble(name,obj.Controller);
        else
            Part = Fuselage(name,obj.Controller);
        end
        
    case 'cabin'
        Part = Cabin(name,obj.Controller);
        
    case 'cargo'
        Part = Cargo(name,obj.Controller);
        
    case 'wing'
        if strcmpi(type,'BoxWing')
            Part = BoxWing(name,obj.Controller);
            %obj.setPartData(Part.FrontWing,partData.frontWing);
%                 obj.setPartData(ThePart.RearWing,partData.rearWing);
%                 partData = rmfield(partData,{'frontWing','rearWing'});
%             end                      
        else
            Part = Wing(name,obj.Controller);
            if strcmpi(type,'Winglet')
                ParentField = 'Winglet';     
            end
        end
        
    case 'engine'
        Part = Engine(name,obj.Controller);
        
    case 'fan'
        Part = Fan(name,obj.Controller);
        
    case 'motor'
        Part = Motor(name,obj.Controller);
    
    case 'landinggear'
        Part = LandingGear(name,obj.Controller);
    case 'dorsalfin'
        Part = DorsalFin(name,obj.Controller);
    case 'connector'
        Part = Connector(name,obj.Controller);
    otherwise
        error(['Unsupported class "' ClassType '" found in XML file!'])
end

if isfield(Attributes,'type')
    Part.Type = type;
end

if isempty(fieldnames(Parent))
    % Add part to the aircraft part list
    obj.Aircraft.addPart(Part);
else
    % Add part to a property of the parent, named 'ParentField'
    if strcmpi(ClassType,'cabin')
        % Cabin exception, which uses a cell array (needlessly)
        Parent.Cabins{end+1} = Part;
    else
        if ~exist('ParentField','var')
            % Make ClassType name upper case (e.g: motor >>> Motor)
            ParentField = [upper(ClassType(1)) ClassType(2:end)];
        end
        Parent.(ParentField)(end+1) = Part;
        % Set parent name as location
        Part.Location = Parent.Name;
    end
end

end
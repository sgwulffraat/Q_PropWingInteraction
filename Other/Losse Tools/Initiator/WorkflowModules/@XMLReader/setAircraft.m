function setAircraft(obj,XML_AC,paxNumber)

% Get aircraft configuration type
if isfield(XML_AC,'type')
    obj.Aircraft.Type = XML_AC.type;
else
    % Detect aircraft type
    % Implemented types:
    % Conventional, Bizjet, Canard, TSA, Prandtl, OvalBlendedWingBody,
    % BlendedWingBody
    
    Parts = obj.Aircraft.Parts;
    FN = fieldnames(Parts);
    typeList = FN;
    for i = 1:length(FN)
        typeList{i} = Parts.(FN{i}).Type;
    end

    if strcmp(Parts.Fuselage.Type,'MultiBubble')
        obj.Aircraft.Type = 'BlendedWingBody';
    elseif strcmp(Parts.Fuselage.Type,'Oval')
        obj.Aircraft.Type = 'OvalBlendedWingBody';
        % Prandtl plane
    elseif strcmp(Parts.MainWing.Type,'BoxWing')
        obj.Aircraft.Type = 'Prandtl';
        % Three surface aircraft
    elseif all( ismember({'MainWing','Canard','HorizontalTail'},typeList) )
        obj.Aircraft.Type = 'ThreeSurface';
        % Canard
    elseif ismember('Canard',typeList)
        obj.Aircraft.Type = 'Canard';
        % Bizjets
    elseif paxNumber < obj.Controller.getSetting('PaxBoundary')
        obj.Aircraft.Type = 'Bizjet';
        % DUUC
    elseif any(ismember('DuctedFan',typeList)) && ... 
          all(~ismember({'HorizontalTail','VerticalTail'},typeList))
        obj.Aircraft.Type = 'DUUC';
    else
        % Conventional aircraft
        obj.Aircraft.Type = 'Conventional';
    end
end

% Get reference values
if isfield(XML_AC,'reference')
    obj.Aircraft.Reference = XML_AC.reference;
end

% Set aircraft name
if isfield(XML_AC,'name')
    obj.Aircraft.Name = XML_AC.name;
else
    obj.Aircraft.Name = [obj.Aircraft.Type ' Aircraft'];
end

if isfield(XML_AC,'description')
    obj.Aircraft.Description = XML_AC.description;
else
    obj.Aircraft.Description = '';
end

% Get design point requirements
if isfield(XML_AC,'designRequirements')
    fn = fieldnames(XML_AC.designRequirements);
    for i = 1:length(fn)
        if strcmp(fn{i},'requirement')
            DR = XML_AC.designRequirements.requirement;
            for j = 1:length(DR)
                obj.Aircraft.Requirements.(DR{j}.name) = DR{j}.value;
            end
        else
            obj.Aircraft.Requirements.(fn{i}) = XML_AC.designRequirements.(fn{i});
        end
    end
end

% Get performance parameters
if isfield(XML_AC,'performance')
    fn = fieldnames(XML_AC.performance);
    for i = 1:length(fn)
        if strcmp(fn{i}, 'parameter')
            PP = XML_AC.performance.parameter;
            for j = 1:length(PP)
                obj.Aircraft.PerformanceParameters.(PP{j}.name) = PP{j}.value;
            end
        else
            obj.Aircraft.PerformanceParameters.(fn{i}) = XML_AC.performance.(fn{i});
        end
    end
end

% Get configuration parameters
if isfield(XML_AC,'configuration')
    fn = fieldnames(XML_AC.configuration);
    for i = 1:length(fn)
        if strcmp(fn{i}, 'parameter')
            CP  = XML_AC.configuration.parameter;
            for j = 1:length(CP)
                obj.Aircraft.ConfigurationParameters.(CP{j}.name) = CP{j}.value;
            end
        else
            obj.Aircraft.ConfigurationParameters.(fn{i}) = XML_AC.configuration.(fn{i});
        end
    end
end

end
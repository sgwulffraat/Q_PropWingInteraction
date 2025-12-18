function determineEngineType(obj,Parts)
% This function determines the engine type by analyzing the components that
% are present within the engine. 

PartNames = fieldnames(Parts);
for i = 1:length(PartNames)
    % Skip non-engine parts
    if ~isa(Parts.(PartNames{i}),'Engine')
        continue
    end
    
    Engine = Parts.(PartNames{i});

    % Check motor types
    types = arrayfun(@(m) m.Type, Engine.Motor,'UniformOutput',0);
    turbine   = any(cellfun(@(t) strcmp(t,'Turbine'),types));
    electric  = any(cellfun(@(t) strcmp(t,'Electric'),types));
    generator = any(cellfun(@(t) strcmp(t,'Generator'),types));
    % Check propulsor types
    types = arrayfun(@(m) m.Type, Engine.Fan,'UniformOutput',0);
    fan       = any(cellfun(@(t) strcmp(t,'Fan'),types));
    propeller = any(cellfun(@(t) strcmp(t,'Propeller'),types));
    
    % Determine engine type
    if turbine && electric && fan 
        type = 'BoostedTurboFan';
    elseif turbine && electric && propeller
        type = 'BoostedTurboProp'; 
    elseif turbine && fan 
        type = 'TurboFan';   
    elseif turbine && propeller && Engine.Ducted
        type = 'DuctedFan';
    elseif turbine && propeller
        type = 'TurboProp';        
    elseif turbine && generator
        type = 'TurboGen';
    elseif electric && fan
        type = 'ElectroFan';
    elseif electric && propeller
        type = 'ElectroProp';
    else
        error('Engine type unknown');
    end
    
    % Write engine type
    Engine.Type = type;
    
    % Set other properties
    if fan
        Engine.Ducted = true;
    end
    if turbine && ~(fan || propeller)
        Engine.ThrustReverser = true;
    end


end

end

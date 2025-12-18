function setParts(obj,Parts)

% Get main part
if (isfield(Parts,'attributes') && isfield(Parts.attributes,'mainPart'))
    obj.Aircraft.MainPart = Parts.attributes.mainPart;
elseif isfield(Parts, 'mainPart')
    obj.Aircraft.MainPart = Parts.mainPart;
    Parts = rmfield(Parts, 'mainPart');
else % assuming fuselage is main part for all configuration
    try
        obj.Aircraft.MainPart = Parts.fuselage.attributes.name;
    catch
        error('No fuselage defined, please set MainPart attribute manually');
    end
end

% Loop over all parts to create objects and implement XML data
obj.readPartData(obj.Aircraft.Parts,Parts);

% Check if MainPart is a part which exists
if ~isfield(obj.Aircraft.Parts,removeSpaces(obj.Aircraft.MainPart))
    error(['MainPart ' obj.Aircraft.MainPart ' does not exist in current aircraft configuration!']);
end

end
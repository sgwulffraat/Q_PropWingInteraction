function tixiAddBooleanElementNS(handle, parentPath, qualifiedName, namespaceURI, boolean)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(parentPath))
        error('Invalid type of argument "parentPath"');
    end

    if not(ischar(qualifiedName))
        error('Invalid type of argument "qualifiedName"');
    end

    if not(ischar(namespaceURI))
        error('Invalid type of argument "namespaceURI"');
    end

    if (ischar(boolean))
        error('Invalid type of argument "boolean"');
    end

    try
        tixi3_matlab('tixiAddBooleanElementNS', handle, parentPath, qualifiedName, namespaceURI, boolean);
    catch err
        error(err.message)
    end
end


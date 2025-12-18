function tixiCreateElementNS(handle, parentPath, qualifiedName, namespaceURI)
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

    try
        tixi3_matlab('tixiCreateElementNS', handle, parentPath, qualifiedName, namespaceURI);
    catch err
        error(err.message)
    end
end


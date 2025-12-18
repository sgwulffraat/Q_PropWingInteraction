function tixiAddIntegerElementNS(handle, parentPath, qualifiedName, namespaceURI, number, format)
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

    if (ischar(number))
        error('Invalid type of argument "number"');
    end

    if not(ischar(format))
        error('Invalid type of argument "format"');
    end

    try
        tixi3_matlab('tixiAddIntegerElementNS', handle, parentPath, qualifiedName, namespaceURI, number, format);
    catch err
        error(err.message)
    end
end


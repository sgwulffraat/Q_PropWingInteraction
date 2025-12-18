function tixiAddTextElementNSAtIndex(handle, parentPath, qualifiedName, namespaceURI, text, index)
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

    if not(ischar(text))
        error('Invalid type of argument "text"');
    end

    if (ischar(index))
        error('Invalid type of argument "index"');
    end

    try
        tixi3_matlab('tixiAddTextElementNSAtIndex', handle, parentPath, qualifiedName, namespaceURI, text, index);
    catch err
        error(err.message)
    end
end


function attrName = tixiGetAttributeName(handle, elementPath, attrIndex)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    if (ischar(attrIndex))
        error('Invalid type of argument "attrIndex"');
    end

    try
        attrName = tixi3_matlab('tixiGetAttributeName', handle, elementPath, attrIndex);
    catch err
        error(err.message)
    end
end


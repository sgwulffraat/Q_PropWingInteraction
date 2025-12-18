function tixiAddTextAttribute(handle, elementPath, attributeName, attributeValue)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    if not(ischar(attributeName))
        error('Invalid type of argument "attributeName"');
    end

    if not(ischar(attributeValue))
        error('Invalid type of argument "attributeValue"');
    end

    try
        tixi3_matlab('tixiAddTextAttribute', handle, elementPath, attributeName, attributeValue);
    catch err
        error(err.message)
    end
end


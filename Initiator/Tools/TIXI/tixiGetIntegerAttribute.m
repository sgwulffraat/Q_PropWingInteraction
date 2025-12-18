function number = tixiGetIntegerAttribute(handle, elementPath, attributeName)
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

    try
        number = tixi3_matlab('tixiGetIntegerAttribute', handle, elementPath, attributeName);
    catch err
        error(err.message)
    end
end


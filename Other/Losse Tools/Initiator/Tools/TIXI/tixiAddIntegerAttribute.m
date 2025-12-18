function tixiAddIntegerAttribute(handle, elementPath, attributeName, number, format)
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

    if (ischar(number))
        error('Invalid type of argument "number"');
    end

    if not(ischar(format))
        error('Invalid type of argument "format"');
    end

    try
        tixi3_matlab('tixiAddIntegerAttribute', handle, elementPath, attributeName, number, format);
    catch err
        error(err.message)
    end
end


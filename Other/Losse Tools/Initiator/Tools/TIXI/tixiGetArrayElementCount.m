function elements = tixiGetArrayElementCount(handle, arrayPath, elementName)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(arrayPath))
        error('Invalid type of argument "arrayPath"');
    end

    if not(ischar(elementName))
        error('Invalid type of argument "elementName"');
    end

    try
        elements = tixi3_matlab('tixiGetArrayElementCount', handle, arrayPath, elementName);
    catch err
        error(err.message)
    end
end


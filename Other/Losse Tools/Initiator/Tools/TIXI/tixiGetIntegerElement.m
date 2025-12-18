function number = tixiGetIntegerElement(handle, elementPath)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    try
        number = tixi3_matlab('tixiGetIntegerElement', handle, elementPath);
    catch err
        error(err.message)
    end
end


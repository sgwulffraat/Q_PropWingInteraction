function elementNames = tixiGetArrayElementNames(handle, arrayPath, elementType)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(arrayPath))
        error('Invalid type of argument "arrayPath"');
    end

    if not(ischar(elementType))
        error('Invalid type of argument "elementType"');
    end

    try
        elementNames = tixi3_matlab('tixiGetArrayElementNames', handle, arrayPath, elementType);
    catch err
        error(err.message)
    end
end


function dimensions = tixiGetArrayDimensions(handle, arrayPath)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(arrayPath))
        error('Invalid type of argument "arrayPath"');
    end

    try
        dimensions = tixi3_matlab('tixiGetArrayDimensions', handle, arrayPath);
    catch err
        error(err.message)
    end
end


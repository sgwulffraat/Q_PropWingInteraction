function [sizes, linearArraySize] = tixiGetArrayDimensionSizes(handle, arrayPath, sizes_size)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(arrayPath))
        error('Invalid type of argument "arrayPath"');
    end

    try
        [sizes, linearArraySize] = tixi3_matlab('tixiGetArrayDimensionSizes', handle, arrayPath, sizes_size);
    catch err
        error(err.message)
    end
end


function dimensionValues = tixiGetArrayDimensionValues(handle, arrayPath, dimension, dimensionValues_size)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(arrayPath))
        error('Invalid type of argument "arrayPath"');
    end

    if (ischar(dimension))
        error('Invalid type of argument "dimension"');
    end

    try
        dimensionValues = tixi3_matlab('tixiGetArrayDimensionValues', handle, arrayPath, dimension, dimensionValues_size);
    catch err
        error(err.message)
    end
end


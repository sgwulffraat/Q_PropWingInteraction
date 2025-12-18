function ret = tixiGetArrayValue(array, dimSize, dimPos, dims)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(array))
        error('Invalid type of argument "array"');
    end

    if (ischar(dimSize))
        error('Invalid type of argument "dimSize"');
    end

    if (ischar(dimPos))
        error('Invalid type of argument "dimPos"');
    end

    if (ischar(dims))
        error('Invalid type of argument "dims"');
    end

    try
        ret = tixi3_matlab('tixiGetArrayValue', array, dimSize, dimPos, dims);
    catch err
        error(err.message)
    end
end


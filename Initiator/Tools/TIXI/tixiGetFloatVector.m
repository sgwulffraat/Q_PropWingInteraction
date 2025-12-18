function vectorArray = tixiGetFloatVector(handle, vectorPath, eNumber)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(vectorPath))
        error('Invalid type of argument "vectorPath"');
    end

    if (ischar(eNumber))
        error('Invalid type of argument "eNumber"');
    end

    try
        vectorArray = tixi3_matlab('tixiGetFloatVector', handle, vectorPath, eNumber);
    catch err
        error(err.message)
    end
end


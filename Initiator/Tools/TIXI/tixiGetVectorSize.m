function nElements = tixiGetVectorSize(handle, vectorPath)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(vectorPath))
        error('Invalid type of argument "vectorPath"');
    end

    try
        nElements = tixi3_matlab('tixiGetVectorSize', handle, vectorPath);
    catch err
        error(err.message)
    end
end


function nChilds = tixiGetNumberOfChilds(handle, elementPath)
    % this file was automatically generated from tixi.h on 2018-06-29

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    try
        nChilds = tixi3_matlab('tixiGetNumberOfChilds', handle, elementPath);
    catch err
        error(err.message)
    end
end


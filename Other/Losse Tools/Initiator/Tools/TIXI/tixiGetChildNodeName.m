function name = tixiGetChildNodeName(handle, parentElementPath, index)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(parentElementPath))
        error('Invalid type of argument "parentElementPath"');
    end

    if (ischar(index))
        error('Invalid type of argument "index"');
    end

    try
        name = tixi3_matlab('tixiGetChildNodeName', handle, parentElementPath, index);
    catch err
        error(err.message)
    end
end


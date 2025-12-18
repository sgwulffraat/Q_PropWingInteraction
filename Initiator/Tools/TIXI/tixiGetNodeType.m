function nodeType = tixiGetNodeType(handle, nodePath)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(nodePath))
        error('Invalid type of argument "nodePath"');
    end

    try
        nodeType = tixi3_matlab('tixiGetNodeType', handle, nodePath);
    catch err
        error(err.message)
    end
end


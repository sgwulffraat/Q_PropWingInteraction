function count = tixiGetNamedChildrenCount(handle, elementPath, childName)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    if not(ischar(childName))
        error('Invalid type of argument "childName"');
    end

    try
        count = tixi3_matlab('tixiGetNamedChildrenCount', handle, elementPath, childName);
    catch err
        error(err.message)
    end
end


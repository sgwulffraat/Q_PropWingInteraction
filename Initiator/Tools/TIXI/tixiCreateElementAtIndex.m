function tixiCreateElementAtIndex(handle, parentPath, elementName, index)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(parentPath))
        error('Invalid type of argument "parentPath"');
    end

    if not(ischar(elementName))
        error('Invalid type of argument "elementName"');
    end

    if (ischar(index))
        error('Invalid type of argument "index"');
    end

    try
        tixi3_matlab('tixiCreateElementAtIndex', handle, parentPath, elementName, index);
    catch err
        error(err.message)
    end
end


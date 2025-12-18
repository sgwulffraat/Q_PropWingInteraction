function tixiAddBooleanElement(handle, parentPath, elementName, boolean)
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

    if (ischar(boolean))
        error('Invalid type of argument "boolean"');
    end

    try
        tixi3_matlab('tixiAddBooleanElement', handle, parentPath, elementName, boolean);
    catch err
        error(err.message)
    end
end


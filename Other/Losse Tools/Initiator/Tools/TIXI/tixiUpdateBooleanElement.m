function tixiUpdateBooleanElement(handle, elementPath, boolean)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    if (ischar(boolean))
        error('Invalid type of argument "boolean"');
    end

    try
        tixi3_matlab('tixiUpdateBooleanElement', handle, elementPath, boolean);
    catch err
        error(err.message)
    end
end


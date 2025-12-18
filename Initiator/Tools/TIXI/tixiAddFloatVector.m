function tixiAddFloatVector(handle, parentPath, elementName, vector, format)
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

    if (ischar(vector))
        error('Invalid type of argument "vector"');
    end

    if not(ischar(format))
        error('Invalid type of argument "format"');
    end

    try
        tixi3_matlab('tixiAddFloatVector', handle, parentPath, elementName, vector, format);
    catch err
        error(err.message)
    end
end


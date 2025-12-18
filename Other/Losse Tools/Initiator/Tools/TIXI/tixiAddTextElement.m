function tixiAddTextElement(handle, parentPath, elementName, text)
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

    if not(ischar(text))
        error('Invalid type of argument "text"');
    end

    try
        tixi3_matlab('tixiAddTextElement', handle, parentPath, elementName, text);
    catch err
        error(err.message)
    end
end


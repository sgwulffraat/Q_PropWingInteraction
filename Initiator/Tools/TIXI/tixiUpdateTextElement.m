function tixiUpdateTextElement(handle, elementPath, text)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(elementPath))
        error('Invalid type of argument "elementPath"');
    end

    if not(ischar(text))
        error('Invalid type of argument "text"');
    end

    try
        tixi3_matlab('tixiUpdateTextElement', handle, elementPath, text);
    catch err
        error(err.message)
    end
end


function tixiAddHeader(handle, toolName, version, authorName)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(toolName))
        error('Invalid type of argument "toolName"');
    end

    if not(ischar(version))
        error('Invalid type of argument "version"');
    end

    if not(ischar(authorName))
        error('Invalid type of argument "authorName"');
    end

    try
        tixi3_matlab('tixiAddHeader', handle, toolName, version, authorName);
    catch err
        error(err.message)
    end
end


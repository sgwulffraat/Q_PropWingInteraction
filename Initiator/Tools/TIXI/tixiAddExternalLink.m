function tixiAddExternalLink(handle, parentPath, url, fileFormat)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(parentPath))
        error('Invalid type of argument "parentPath"');
    end

    if not(ischar(url))
        error('Invalid type of argument "url"');
    end

    if not(ischar(fileFormat))
        error('Invalid type of argument "fileFormat"');
    end

    try
        tixi3_matlab('tixiAddExternalLink', handle, parentPath, url, fileFormat);
    catch err
        error(err.message)
    end
end


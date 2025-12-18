function tixiUIDSetToXPath(handle, xPath, uID)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xPath))
        error('Invalid type of argument "xPath"');
    end

    if not(ischar(uID))
        error('Invalid type of argument "uID"');
    end

    try
        tixi3_matlab('tixiUIDSetToXPath', handle, xPath, uID);
    catch err
        error(err.message)
    end
end


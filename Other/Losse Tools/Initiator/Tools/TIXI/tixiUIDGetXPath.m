function xPath = tixiUIDGetXPath(handle, uID)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(uID))
        error('Invalid type of argument "uID"');
    end

    try
        xPath = tixi3_matlab('tixiUIDGetXPath', handle, uID);
    catch err
        error(err.message)
    end
end


function tixiSaveAndRemoveDocument(handle, xmlFilename)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xmlFilename))
        error('Invalid type of argument "xmlFilename"');
    end

    try
        tixi3_matlab('tixiSaveAndRemoveDocument', handle, xmlFilename);
    catch err
        error(err.message)
    end
end


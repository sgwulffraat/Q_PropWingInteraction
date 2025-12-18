function tixiSchemaValidateWithDefaultsFromFile(handle, xsdFilename)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xsdFilename))
        error('Invalid type of argument "xsdFilename"');
    end

    try
        tixi3_matlab('tixiSchemaValidateWithDefaultsFromFile', handle, xsdFilename);
    catch err
        error(err.message)
    end
end


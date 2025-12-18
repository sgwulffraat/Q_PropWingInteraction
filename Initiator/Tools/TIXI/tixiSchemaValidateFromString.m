function tixiSchemaValidateFromString(handle, xsdString)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xsdString))
        error('Invalid type of argument "xsdString"');
    end

    try
        tixi3_matlab('tixiSchemaValidateFromString', handle, xsdString);
    catch err
        error(err.message)
    end
end


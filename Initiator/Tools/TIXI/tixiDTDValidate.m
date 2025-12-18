function tixiDTDValidate(handle, DTDFilename)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(DTDFilename))
        error('Invalid type of argument "DTDFilename"');
    end

    try
        tixi3_matlab('tixiDTDValidate', handle, DTDFilename);
    catch err
        error(err.message)
    end
end


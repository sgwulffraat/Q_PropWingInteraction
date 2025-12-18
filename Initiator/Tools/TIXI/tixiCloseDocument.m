function tixiCloseDocument(handle)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    try
        tixi3_matlab('tixiCloseDocument', handle);
    catch err
        error(err.message)
    end
end


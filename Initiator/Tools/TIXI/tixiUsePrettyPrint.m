function tixiUsePrettyPrint(handle, usePrettyPrint)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if (ischar(usePrettyPrint))
        error('Invalid type of argument "usePrettyPrint"');
    end

    try
        tixi3_matlab('tixiUsePrettyPrint', handle, usePrettyPrint);
    catch err
        error(err.message)
    end
end


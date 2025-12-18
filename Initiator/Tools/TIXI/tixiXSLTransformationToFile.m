function tixiXSLTransformationToFile(handle, xslFilename, resultFilename)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xslFilename))
        error('Invalid type of argument "xslFilename"');
    end

    if not(ischar(resultFilename))
        error('Invalid type of argument "resultFilename"');
    end

    try
        tixi3_matlab('tixiXSLTransformationToFile', handle, xslFilename, resultFilename);
    catch err
        error(err.message)
    end
end


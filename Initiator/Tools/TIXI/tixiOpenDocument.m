function handle = tixiOpenDocument(xmlFilename)
    % this file was automatically generated from tixi.h on 2018-06-29

    if not(ischar(xmlFilename))
        error('Invalid type of argument "xmlFilename"');
    end

    try
        handle = tixi3_matlab('tixiOpenDocument', xmlFilename);
    catch err
        error(err.message)
    end
end


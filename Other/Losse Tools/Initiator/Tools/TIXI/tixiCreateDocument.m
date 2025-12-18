function handle = tixiCreateDocument(rootElementName)
    % this file was automatically generated from tixi.h on 2019-11-12

    if not(ischar(rootElementName))
        error('Invalid type of argument "rootElementName"');
    end

    try
        handle = tixi3_matlab('tixiCreateDocument', rootElementName);
    catch err
        error(err.message)
    end
end


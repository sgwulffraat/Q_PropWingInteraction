function handle = tixiImportFromString(xmlImportString)
    % this file was automatically generated from tixi.h on 2019-11-12

    if not(ischar(xmlImportString))
        error('Invalid type of argument "xmlImportString"');
    end

    try
        handle = tixi3_matlab('tixiImportFromString', xmlImportString);
    catch err
        error(err.message)
    end
end


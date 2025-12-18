function handle = tixiOpenDocumentFromHTTP(httpURL)
    % this file was automatically generated from tixi.h on 2019-11-12

    if not(ischar(httpURL))
        error('Invalid type of argument "httpURL"');
    end

    try
        handle = tixi3_matlab('tixiOpenDocumentFromHTTP', httpURL);
    catch err
        error(err.message)
    end
end


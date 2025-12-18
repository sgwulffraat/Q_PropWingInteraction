function tixiRegisterNamespace(handle, namespaceURI, prefix)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(namespaceURI))
        error('Invalid type of argument "namespaceURI"');
    end

    if not(ischar(prefix))
        error('Invalid type of argument "prefix"');
    end

    try
        tixi3_matlab('tixiRegisterNamespace', handle, namespaceURI, prefix);
    catch err
        error(err.message)
    end
end


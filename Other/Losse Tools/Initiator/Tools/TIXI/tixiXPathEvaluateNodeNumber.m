function number = tixiXPathEvaluateNodeNumber(handle, xPathExpression)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(xPathExpression))
        error('Invalid type of argument "xPathExpression"');
    end

    try
        number = tixi3_matlab('tixiXPathEvaluateNodeNumber', handle, xPathExpression);
    catch err
        error(err.message)
    end
end


function [x, y, z] = tixiGetPoint(handle, pointParentPath)
    % this file was automatically generated from tixi.h on 2019-11-12

    if (ischar(handle))
        error('Invalid type of argument "handle"');
    end

    if not(ischar(pointParentPath))
        error('Invalid type of argument "pointParentPath"');
    end

    try
        [x, y, z] = tixi3_matlab('tixiGetPoint', handle, pointParentPath);
    catch err
        error(err.message)
    end
end


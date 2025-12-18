function ret = tixiGetVersion()
    % this file was automatically generated from tixi.h on 2019-11-12

    try
        ret = tixi3_matlab('tixiGetVersion');
    catch err
        error(err.message)
    end
end


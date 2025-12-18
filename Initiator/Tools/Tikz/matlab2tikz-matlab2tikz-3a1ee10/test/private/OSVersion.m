function [formatted, OSType, OSVersion] = OSVersion()
    if ismac
        OSType = 'Mac OS';
        [dummy, OSVersion] = jsystem('sw_vers -productVersion'); %#ok
    elseif ispc
        OSType = '';% will already contain Windows in the output of `ver`
        [dummy, OSVersion] = jsystem('ver'); %#ok
    elseif isunix
        OSType = 'Unix';
        [dummy, OSVersion] = jsystem('uname -r'); %#ok
    else
        OSType = '';
        OSVersion = '';
    end
    formatted = strtrim([OSType ' ' OSVersion]);
end

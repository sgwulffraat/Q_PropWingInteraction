function value = getSetting(obj,key)
%GETSETTING Gets setting from the XML file, returns NaN if setting does not exist

name = lower(matlab.lang.makeValidName(key));
if isfield(obj.Settings, name)
    value = obj.Settings.(name);
else
    value = NaN;
end

end
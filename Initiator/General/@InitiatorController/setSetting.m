function setSetting(obj,key,value)
%SETSETTING Sets setting with a new value.

NewKey = lower(matlab.lang.makeValidName(key));

if ~isfield(obj.Settings,NewKey)
    error('Setting "%s" does not exist!',key)
end

obj.Settings.(NewKey) = value;

end
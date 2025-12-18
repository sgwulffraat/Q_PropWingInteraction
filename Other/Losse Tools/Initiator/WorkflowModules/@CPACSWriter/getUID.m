function uid = getUID(obj,partName)
%GETUID

idx = ismember(obj.InternalData.AllNames,partName);
if ~any(idx)
    idx(1) = 1;
end
uid = obj.InternalData.AllUIDs{idx};

end
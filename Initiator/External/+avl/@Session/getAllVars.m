function varStruct = getAllVars(dataString)

matches = regexp(dataString, '(\S+\s+=\s+)[-\d.]+', 'match');
varStruct = struct;
for i = 1:length(matches)
    name = regexp(matches{i}, '\S*(?=\s*=\s*)', 'match', 'once');
    name = avl.Session.validFieldname(name);
    value = regexp(matches{i}, '(?<=\S\s*=\s*)[-\d.]*', 'match', 'once');
    value = str2double(value);
    varStruct.(name) = value;
end

end
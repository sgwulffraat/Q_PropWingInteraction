function outStruct = replaceControlNames(inStruct, controlsDict)

outStruct = inStruct;
names = fieldnames(inStruct);
for idx = 1:length(names)
    name = names{idx};
    control = regexp(name, 'd\d+', 'match', 'once');
    if ~isempty(control)
        newName = regexprep(name, 'd\d+', controlsDict(control));
        outStruct.(newName) = outStruct.(name);
        outStruct = rmfield(outStruct, name);
    end
end

end
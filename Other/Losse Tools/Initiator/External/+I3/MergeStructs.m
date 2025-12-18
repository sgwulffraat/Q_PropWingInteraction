function merged = MergeStructs(first,second)
%MERGESTRUCTS Merges structs, second overwrites first

if isempty(first)
    merged = second;
    return
end

if isempty(second)
    merged = first;
    return
end

if numel(first) ~= numel(second)
  error('Cannot merge arrays of structs of different size');
end

fields = fieldnames(second);
merged = first;
for idx = 1:numel(fields)
    for jdx = 1:numel(second)
        merged(jdx).(fields{idx}) = second(jdx).(fields{idx});
    end
end

end

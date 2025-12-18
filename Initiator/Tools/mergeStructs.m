function [S] = mergeStructs(A,B)
%MERGESTRUCTS Merges structs, structs in first struct have preference
%before second struct

fieldsA = sort(fieldnames(A));
fieldsB = sort(fieldnames(B));

S = struct;

for i = 1:length(fieldsA)
    S.(fieldsA{i}) = A.(fieldsA{i});
end
for i = 1:length(fieldsB)
    if ~isfield(S,fieldsB{i})
        S.(fieldsB{i}) = B.(fieldsB{i});
    end
end

end


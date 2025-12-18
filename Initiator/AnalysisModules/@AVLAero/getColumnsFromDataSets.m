function result = getColumnsFromDataSets(resultStruct, path, columnName)

tableStruct = AVLAero.getParameterInStruct(resultStruct, path);
names = fieldnames(tableStruct(1));
header = tableStruct(1).(names{1}).Properties.VarNames;

if ~contains(columnName, header)
    error('Variable %s not found in dataset.', columnName);
end

tSize = size(tableStruct);
result = struct.empty;
for nIdx = 1:length(names)
    lbl = names{nIdx};
    for idx = 1:tSize(1)
        for jdx = 1:tSize(2)
            for kidx = 1:tSize(3)
                result(idx,jdx,kidx).(lbl) = tableStruct(idx,jdx,kidx).(lbl).(columnName);
            end
        end
    end
end

end
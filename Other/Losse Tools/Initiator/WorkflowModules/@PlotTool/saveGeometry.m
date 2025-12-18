function saveGeometry(obj,format)
%SAVEGEOMETRY Saves geometry (currently .obj is supported)

v = ver;
if any(strcmp('Parallel Computing Toolbox', {v.Name})) && ~isempty(getCurrentTask())
    return;
end

formats = {'obj'};

if ~ismember(format,formats)
    disp('Unkown file-format!');
    return
end

AllParts = obj.Aircraft.findPart('AllParts');

switch format
    case 'obj'
        for i = 1:length(AllParts)
            [X,Y,Z] = AllParts{i}.getGeometry;
            obj.saveobjmesh(strcat(AllParts{i}.Name,'.obj'),X,Y,Z);
            if isa(AllParts{i},'Wing') && AllParts{i}.Winglets
                for j = 1:length(AllParts{i}.Winglet)
                    [X,Y,Z] = AllParts{i}.Winglet(j).getGeometry;
                    obj.saveobjmesh(strcat(AllParts{i}.Name,['-winglet-' num2str(j) '.obj']),X,Y,Z);
                end
            end
        end
end
    

end


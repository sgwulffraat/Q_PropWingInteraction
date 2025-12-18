function CrossArea = getSurfaceCrossArea(Model,Name)

Beams = getSurfaceBeams(Model,Name);

Elements = [];
for i = 1:length(Beams)
    Elements = cat(2,Elements,Model.BeamNodes(Beams(i),:));
end

Nodes = [];
for i = 1:length(Elements)
    Nodes = cat(1,Nodes,Model.NodalNodes(Elements(i)));
end

Nodes = unique(Nodes,'stable');
ElementsNew = [];
for i = 1:length(Nodes)
    El = find((Model.NodalNodes==Nodes(i)));
    for j = 1:length(El)
        if any(El(j) == Elements)
            ElementsNew = cat(1,ElementsNew,El(j));
            break
        end
    end
end

CrossArea= [];

for i = 1:length(ElementsNew)
    CrossArea = cat(1,CrossArea,Model.CrossArea(ElementsNew(i),:));
end

end
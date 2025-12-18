function Twists = getSurfaceTwists(Model,Name)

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

Twists= [];

for i = 1:length(ElementsNew)
    Twists = cat(1,Twists,Model.Twists(ElementsNew(i)));
end

end
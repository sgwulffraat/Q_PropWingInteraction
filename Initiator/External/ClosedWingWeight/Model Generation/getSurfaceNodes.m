function NodeNos = getSurfaceNodes(Model,Name)

Beams = getSurfaceBeams(Model,Name);

Elements = [];
for i = 1:length(Beams)
    Elements = cat(2,Elements,Model.BeamNodes(Beams(i),:));
end

Nodes = [];
for i = 1:length(Elements)
    Nodes = cat(1,Nodes,Model.NodalNodes(Elements(i)));
end

NodeNos = unique(Nodes,'stable');
end
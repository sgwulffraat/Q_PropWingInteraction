function NodePos = getBeamNodePos(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

NodePos = [];

for i = 1:length(Elements)
    NodePos = cat(1,NodePos,Model.NodePositions(Elements(i),:));
end

end
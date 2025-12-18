function NodePos = getBeamRearSparPos(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

NodePos = [];

for i = 1:length(Elements)
    NodePos = cat(1,NodePos,Model.RearSparPos(Elements(i),:));
end

end
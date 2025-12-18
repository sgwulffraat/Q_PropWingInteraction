function NodePos = getBeamFrontSparPos(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

NodePos = [];

for i = 1:length(Elements)
    NodePos = cat(1,NodePos,Model.FrontSparPos(Elements(i),:));
end

end
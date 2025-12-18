function A = getBeamNodeCrossAreas(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

A = [];

for i = 1:length(Elements)
    A = cat(1,A,Model.CrossArea(Elements(i),:));
end

end
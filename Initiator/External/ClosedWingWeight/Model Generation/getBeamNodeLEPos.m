function LEPos = getBeamNodeLEPos(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

LEPos = [];

for i = 1:length(Elements)
    LEPos = cat(1,LEPos,Model.LEPositions(Elements(i),:));
end

end
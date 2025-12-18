function TEPos = getBeamNodeTEPos(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

TEPos = [];

for i = 1:length(Elements)
    TEPos = cat(1,TEPos,Model.TEPositions(Elements(i),:));
end

end
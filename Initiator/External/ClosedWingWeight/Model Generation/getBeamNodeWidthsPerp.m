function W = getBeamNodeWidthsPerp(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

W = [];

for i = 1:length(Elements)
    W = cat(1,W,Model.wPerp(Elements(i),:));
end

end
function W = getBeamNodeWidths(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

W = [];

for i = 1:length(Elements)
    W = cat(1,W,Model.w(Elements(i),:));
end

end
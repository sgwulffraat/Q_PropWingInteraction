function H = getBeamNodeHeights(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

H = [];

for i = 1:length(Elements)
    H = cat(1,H,Model.h(Elements(i),:));
end

end
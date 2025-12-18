function H = getBeamNodey_c(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

H = [];

for i = 1:length(Elements)
    H = cat(1,H,Model.y_c(Elements(i),:));
end

end
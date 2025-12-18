function H = getBeamNodez_cUp(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

H = [];

for i = 1:length(Elements)
    H = cat(1,H,Model.z_cUp(Elements(i),:));
end

end
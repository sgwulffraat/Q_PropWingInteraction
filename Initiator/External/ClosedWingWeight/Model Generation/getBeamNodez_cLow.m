function H = getBeamNodez_cLow(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

H = [];

for i = 1:length(Elements)
    H = cat(1,H,Model.z_cLow(Elements(i),:));
end

end
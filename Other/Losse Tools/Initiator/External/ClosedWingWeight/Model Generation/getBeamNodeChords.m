function H = getBeamNodeChords(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

H = [];

for i = 1:length(Elements)
    H = cat(1,H,Model.Chords(Elements(i),:));
end

end
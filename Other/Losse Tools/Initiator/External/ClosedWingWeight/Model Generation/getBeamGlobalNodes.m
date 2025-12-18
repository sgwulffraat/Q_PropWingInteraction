function GlobalNodes = getBeamGlobalNodes(Model,BeamNo)

Elements = Model.BeamNodes(BeamNo,:);

GlobalNodes = [];
for i = 1:length(Elements)
    GlobalNodes = cat(1,GlobalNodes,Model.NodalNodes(Elements(i)));
end

end
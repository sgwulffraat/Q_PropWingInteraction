function plotDeformations(self, axisHandle, options)
%PLOTDEFORMATIONS Plot the FEM model deformations

defaultOptions.ShowTitle = true;
options = I3.MergeStructs(defaultOptions, options);

% Use matlab color map
colors = colormap('lines');

% get model size
positions = vertcat(self.Nodes.Location);

modelSize = max(max(positions) - min(positions));

% Get results
results = self.Results;

nodeIds = [self.Nodes.Id];
resultNodeIds = [results.nodes.id];

% get deformation scaling
maxDisplacement = max(abs([results.nodes.displacements]));

% largest deformation is 5% of model size
scalingFactor = 0.05 * modelSize / maxDisplacement;

% plot elements
for eIdx = 1:length(results.elements)
    % get node locations
    elNodes = results.elements(eIdx).nodes;
    elNodeResults = results.nodes(ismember(resultNodeIds,elNodes));
    elNodeDisplacements = vertcat(elNodeResults.displacements);
    elNodeLocations = vertcat(self.Nodes(ismember(nodeIds,elNodes)).Location);
    deform = elNodeLocations + elNodeDisplacements*scalingFactor;
    
    line(axisHandle,deform(:,1),deform(:,2),deform(:,3), 'Color', colors(5,:));
end

if options.ShowTitle
    title(axisHandle, ['Max deformation: ' num2str(maxDisplacement)]);
end

end

function plotModel(self, axisHandle, options)
%PLOTMODEL Plot the FEM model

defaultOptions.ShowNodes = true;
defaultOptions.ShowElements = true;
defaultOptions.ShowForces = true;
defaultOptions.ShowMoments = false;
defaultOptions.ShowConstraints = true;
defaultOptions.ShowTitle = true;
defaultOptions.ShowLabels = false;
options = I3.MergeStructs(defaultOptions, options);

% Use matlab color map
colors = colormap('lines');

% get model size
positions = vertcat(self.Nodes.Location);

modelSize = max(max(positions) - min(min(positions)));

% Make sure nodes and elements are numbered
self.prepare;

% plot elements
nElements = length(self.Elements);

if options.ShowElements
    for eIdx = 1:nElements
        nElNodes = length(self.Elements(eIdx).Nodes);
        locs = zeros(nElNodes,3);
        for nIdx = 1:nElNodes
            locs(nIdx,:) = self.Elements(eIdx).Nodes(nIdx).Location;
        end
        
        textLoc = locs(1,:) + diff(locs)/2;
        eLabel = ['E' num2str(self.Elements(eIdx).Id)];
        
        line(axisHandle,locs(:,1),locs(:,2),locs(:,3), 'Color', colors(1,:));
        if options.ShowLabels
            text(axisHandle,textLoc(1),textLoc(2),textLoc(3), eLabel);
        end
    end
end

% plot nodes
nodeIds = arrayfun(@(node) node.Id, self.Nodes);
nNodes = length(self.Nodes);

if options.ShowNodes
    locs = zeros(nNodes,3);
    for nIdx = 1:nNodes
        locs(nIdx,:) = self.Nodes(nIdx).Location;
    end
    nodeLabels = arrayfun(@(n) num2str(n), nodeIds, 'UniformOutput', false);
    
    plot3(axisHandle,locs(:,1),locs(:,2),locs(:,3),'.', 'MarkerSize', 10, 'MarkerEdgeColor', colors(2,:));
    if options.ShowLabels
        text(axisHandle,locs(:,1),locs(:,2),locs(:,3),nodeLabels,'HorizontalAlignment','center');
    end
end

% plot boundary conditions
maxForceMagnitude = 0;
for bIdx = 1:length(self.BoundaryConditions)
    currentBc = self.BoundaryConditions(bIdx);
    if isa(self.BoundaryConditions(bIdx), 'aswe.ForceMoment')
        loads = currentBc.getAllValues;
        loads(isnan(loads)) = 0;
        cMagnitude = max(max(loads(:,1:3)));
        if cMagnitude > maxForceMagnitude
            maxForceMagnitude = cMagnitude;
        end
    end
end

% largest force is 25% of model size
forceScaling = 0.25 * modelSize / maxForceMagnitude;

for bIdx = 1:length(self.BoundaryConditions)
    currentBc = self.BoundaryConditions(bIdx);
    loc = vertcat(self.Nodes(ismember(nodeIds,currentBc.OnNode)).Location);
    if isa(currentBc, 'aswe.DisplacementRotation') && options.ShowConstraints
        plot3(axisHandle,loc(1),loc(2),loc(3),'o', 'MarkerSize', 10, 'MarkerEdgeColor', colors(3,:));
    elseif isa(currentBc, 'aswe.ForceMoment')
        loads = currentBc.getAllValues;
        loads(isnan(loads)) = 0;
        if options.ShowForces
            forces = loads(:,1:3)*forceScaling;
            quiver3(axisHandle,loc(:,1),loc(:,2),loc(:,3),...
                forces(:,1),forces(:,2),forces(:,3),'Color',colors(4,:));
        end
        if options.ShowMoments
            momentsVec = normalizeVector3d(loads(:,4:6));
            quiver3(axisHandle,loc(:,1),loc(:,2),loc(:,3),...
                momentsVec(:,1),momentsVec(:,2),momentsVec(:,3),'Color',colors(5,:));
        end
    end
end


if options.ShowTitle
    title(axisHandle,['Model: ' num2str(nElements) ' elements and ' num2str(nNodes) ' nodes']);
end

end

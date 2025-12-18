function prepare(self)
%PREPARE Prepare model for solving; fixes node and element ids

% Skip if already prepared
if self.IsPrepared
    return
end

% Fix element and node ids
for eIdx = 1:length(self.Elements)
    if isempty(self.Elements(eIdx).Id)
        self.Elements(eIdx).Id = self.nextElement;
    end
    for nIdx = 1:length(self.Elements(eIdx).Nodes)
        if isempty(self.Elements(eIdx).Nodes(nIdx).Id)
            self.Elements(eIdx).Nodes(nIdx).Id = self.nextNode;
        end
    end
end

% Check for dupplicate nodes
nodes = self.Nodes;
nodeLocations = vertcat(nodes.Location);
[u,idx] = unique(nodeLocations, 'rows', 'first');
hasDuplicates = size(u,1) < size(nodeLocations,1);
idxDupRows = setdiff(1:size(nodeLocations,1), idx);
dupLocations = nodeLocations(idxDupRows,:);

if hasDuplicates
    for idx = 1:size(dupLocations,1)
        warning('Duplicate node at: [%g, %g, %g].', dupLocations(idx,:));
    end
end

for bIdx = 1:length(self.BoundaryConditions)
    if isa(self.BoundaryConditions(bIdx).OnNode, 'aswe.Node')
        self.BoundaryConditions(bIdx).OnNode = [self.BoundaryConditions(bIdx).OnNode.Id];
    end
end

self.IsPrepared = true;

end

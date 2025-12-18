function nodes = createNodes(self)
locations = self.NodeLocations;

nodes = aswe.Node.empty;
for idx = 1:size(locations,1)
    nodes(idx) = aswe.Node('Id',idx,'Location',locations(idx,:));
end
end
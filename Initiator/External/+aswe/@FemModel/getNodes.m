function [nodes, nodeIdxs] = getNodes(self)
%GETNODES get all unique nodes

nElements = length(self.Elements);
nodeIdxs = zeros(1,nElements*2);  % assume 2 nodes per element
nodes = aswe.Node.empty(nElements*2,0);
for eIdx = 1:nElements
    nIdx = 2*eIdx-1;
    elementNodes = self.Elements(eIdx).Nodes;
    nodeIdxs(nIdx:nIdx+1) = arrayfun(@(node) node.Id, elementNodes);
    nodes(nIdx:nIdx+1) = elementNodes;
end
[nodeIdxs, idx] = unique(nodeIdxs);
nodes = nodes(idx);
end
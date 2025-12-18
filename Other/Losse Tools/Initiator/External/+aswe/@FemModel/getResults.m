function results = getResults(self)
%GETRESULTS Returns the model result struct

[loads, deformations] = solve(self);
nodes = self.Nodes;
nNodes = length(nodes);

nDof = length(self.DegreesOfFreedom);

nodeResults = struct.empty(nNodes,0);
for nIdx = 1:nNodes
    pos = self.mIndices(self.NodeIndices==nodes(nIdx).Id);
    rIdx = pos:pos+nDof-1;
    nodeTransforms = deformations(rIdx);
    nodeLoads = loads(rIdx);
    
    nodeResults(nIdx).id = nodes(nIdx).Id;
    nodeResults(nIdx).displacements = nodeTransforms(1:3)';
    nodeResults(nIdx).forces = nodeLoads(1:3)';
    if nDof == 6
        nodeResults(nIdx).rotations = nodeTransforms(4:6)';
        nodeResults(nIdx).moments = nodeLoads(4:6)';
    end
end

% sort the struct in acending node numbering
[~, order] = sort([nodeResults(:).id]);
nodeResults = nodeResults(order);

% get node numbers for lookup to generate element results
nodeIds = arrayfun(@(res) res.id, nodeResults);

nElements = length(self.Elements);
ElementResults = struct.empty(nElements,0);

for eIdx = 1:nElements
    element = self.Elements(eIdx);
    
    elNodeIds = arrayfun(@(node) node.Id, element.Nodes);
    elNodeResults = nodeResults(ismember(nodeIds, elNodeIds));
    elDisplacements = [elNodeResults.displacements];
    if nDof == 6
        elRotations = [elNodeResults.rotations];
        
        elDeformations = zeros(length(elNodeResults)*nDof,1);
        for idx = 1:length(elNodeResults)
            elDeformations(6*idx-5:6*idx) = ...
                [elDisplacements(3*idx-2:3*idx) elRotations(3*idx-2:3*idx)];
        end
    else
        elDeformations = elDisplacements';
    end
    
    % Global cs results
    ElLoads = element.StiffnessMatrix * elDeformations;
    
    % Transform to element cs
    dcm = element.getDcmMatrix;
    locElLoads = dcm * ElLoads;
    
    
    ElementResults(eIdx).id = element.Id;
    ElementResults(eIdx).length = element.Length;
    ElementResults(eIdx).nodes = [element.Nodes.Id];
    if nDof == 6
        ElementResults(eIdx).global.forces = [ElLoads(1:3) ElLoads(7:9)];
        ElementResults(eIdx).local.forces = [locElLoads(1:3) locElLoads(7:9)];
        ElementResults(eIdx).global.moments = [ElLoads(4:6) ElLoads(10:12)];
        ElementResults(eIdx).local.moments = [locElLoads(4:6) locElLoads(10:12)];
    else
        ElementResults(eIdx).global.forces = [ElLoads(1:3) ElLoads(4:6)];
        ElementResults(eIdx).local.forces = [locElLoads(1:3) locElLoads(4:6)];
    end
end

% sort the struct in acending element numbering
[~, order] = sort([ElementResults(:).id]);
ElementResults = ElementResults(order);

results = struct;
results.nodes = nodeResults;
results.elements = ElementResults;

end

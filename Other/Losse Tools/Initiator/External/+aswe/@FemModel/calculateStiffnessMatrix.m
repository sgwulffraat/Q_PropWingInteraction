function k = calculateStiffnessMatrix(self)
%CALCULATESTIFFNESSMATRIX Assemble the global stiffness matrix

nElements = length(self.Elements);
nodes = self.NodeIndices;
nNodes = length(nodes);
dofLabels = self.DegreesOfFreedom;
maxDof = length(dofLabels);  % maximum number of DOF, determines matrix size

k = sparse(nNodes*maxDof,nNodes*maxDof);
for eIdx = 1:nElements
    element = self.Elements(eIdx);
    nDof = length(element.DegreesOfFreedom);
    
    % indices of the DOF of the element
    dofIdx = find(ismember(dofLabels,element.DegreesOfFreedom));
    n = length(element.Nodes);
    
    % position of the first DOF in the full matrix
    positions = zeros(1,n);
    for nIdx = 1:n
        positions(nIdx) = find(nodes==element.Nodes(nIdx).Id);
    end
    
    % split element stiffness matrix in submatrices and place in
    % global siffness matrix
    splitK = mat2cell(element.StiffnessMatrix,repmat(nDof,1,n),repmat(nDof,1,n));
    for iIdx = 1:n
        for jIdx = 1:n
            rStartIdx = maxDof*positions(iIdx)-maxDof+1;
            cStartIdx = maxDof*positions(jIdx)-maxDof+1;
            
            rIdx = rStartIdx + (dofIdx-1);
            cIdx = cStartIdx + (dofIdx-1);
            k(rIdx,cIdx) = k(rIdx,cIdx) + splitK{iIdx,jIdx};
        end
    end
end
self.mIndices = maxDof*(1:nNodes)-maxDof+1;
end

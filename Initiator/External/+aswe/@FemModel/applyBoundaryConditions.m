function [kMat, rhsVec] = applyBoundaryConditions(self)
%APPLYBOUNDARYCONDITIONS Apply model boundary conditions and loads

nDof = length(self.DegreesOfFreedom);
kMat = self.StiffnessMatrix;

modelDof = size(kMat,1);
rhsVec = sparse(modelDof,1);

nodeNumbers = reshape(repmat(self.NodeIndices,nDof,1),[],1);

hasConstraintBC = false(modelDof,1);
hasLoadBC = false(modelDof,1);

for bIdx = 1:length(self.BoundaryConditions)
    currentBc = self.BoundaryConditions(bIdx);
    if isempty(currentBc.OnNode)
        error('Boundary condition %i is not assigned to a node.', bIdx);
    end
    
    if ~ismember(currentBc.OnNode, self.NodeIndices)
        error('Invalid node id on boundary condition %i.', bIdx);
    end
    
    % get indices of the BC DOF
    kIdx = self.mIndices(ismember(self.NodeIndices,currentBc.OnNode));
    nNodes = length(kIdx);
    dofIdx = zeros(1,nDof*nNodes);
    for k = 1:nNodes
        idx = nDof*(k-1)+1;
        dofIdx(idx:idx+nDof-1) = kIdx(k):kIdx(k)+(nDof-1);
    end
    
    % get BC direction cosines matrix
    dcm = currentBc.CoordinateSystem.DCMatrix;
    
    if isa(currentBc, 'aswe.DisplacementRotation')
        allDof = aswe.DisplacementRotation.getAllDof();
        
        % logical array of activated DOF
        allValues = currentBc.getAllValues;
        hasDeformation = ~isnan(allValues);
        hasDeformation = hasDeformation(1:nDof);
        
        % values of the deformations
        deformations = allValues(hasDeformation);
        
        % indices and logical mask of activated deformations
        dofIdx = dofIdx(hasDeformation);
        dofMask = false(modelDof,1);
        dofMask(dofIdx) = true;
        hasConstraintBC = hasConstraintBC | dofMask;
        
        overDefined = hasConstraintBC & hasLoadBC;
        if any(overDefined)
            override = find(overDefined);
            for idx = 1:length(override)
                loadIdx = mod(override(idx),nDof);
                if loadIdx == 0
                    loadIdx = nDof;
                end
                warning('Initiator:loadIgnored',...
                    'Boundary condition %s on node %i supresses load/moment.', ...
                    allDof{loadIdx}, nodeNumbers(override(idx)));
            end
            hasLoadBC(hasConstraintBC & hasLoadBC) = false;
        end
        
        % transform stiffness matrix and RHS vector to BC
        % coordinate system.
        dcms = repmat({dcm},1,modelDof/3);
        T = sparse(blkdiag(dcms{:}));
        rhsVec = T * rhsVec;
        kMat = T * kMat * T.';
        
        % Set rhs to deformations
        rhsVec(dofMask) = deformations;
        
        % loads to subtract from non-constraint rows of RHS
        inducedLoads = sum(kMat(:,dofMask) .* deformations,2);
        rhsVec(~hasConstraintBC) = rhsVec(~hasConstraintBC) - inducedLoads(~hasConstraintBC);
        
        % Set rows and columns of activated DOF to zero
        kMat(:,dofIdx) = 0;
        kMat(dofIdx,:) = 0;
        
        % Set DOF diagonal to 1
        kMat(dofIdx,dofIdx) = eye(length(dofIdx));
        
        % Transfer back to global CS
        rhsVec = T.' * rhsVec;
        kMat = T.' * kMat * T;
        
    elseif isa(currentBc, 'aswe.ForceMoment')
        allLoads = aswe.ForceMoment.getAllDof();
        
        % logical array of activated DOF
        allValues = currentBc.getAllValues;
        hasLoad = ~isnan(allValues);
        hasLoad = hasLoad(:,1:nDof);
        
        % make a row vector (now is one row per node in the case of multiple nodes)
        allValues = reshape(transpose(allValues),1,[]);
        hasLoad = reshape(transpose(hasLoad),1,[]);
        
        % values of the loads
        loads = allValues(hasLoad);
        loadsVec = sparse(dofIdx(hasLoad), ones(1,length(loads)), loads, modelDof,1);
        
        % transform loads to global CS
        dcms = repmat({dcm},1,modelDof/3);
        T = sparse(blkdiag(dcms{:}));
        loadsVec = T.' * loadsVec;
        
        % Check for overdefined nodes, ignore loads on constrained DOF
        loadMask = logical(loadsVec);
        overDefined = hasConstraintBC & (hasLoadBC | loadMask);
        if any(overDefined)
            ignored = find(overDefined);
            for idx = 1:length(ignored)
                loadIdx = mod(ignored(idx),nDof);
                if loadIdx == 0
                    loadIdx = nDof;
                end
                warning('Initiator:loadIgnored',...
                    '%s on node %i ignored, since a contraint is defined.', ...
                    allLoads{loadIdx}, nodeNumbers(ignored(idx)));
            end
            loadMask(overDefined) = false;
        end
        hasLoadBC = hasLoadBC | loadMask;
        
        % Add loads to RHS vector
        rhsVec(loadMask) = rhsVec(loadMask) + loadsVec(loadMask);
    else
        error('Unknown boundary condition: %i.', bIdx);
    end
end
end

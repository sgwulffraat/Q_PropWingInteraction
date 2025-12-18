function model = createFemModel(self)
%CREATEFEMMODEL Creates the FEM model

nodeNumbers = [self.Nodes.Id];
boundaryConditions = self.getBoundaryConditions;
beams = self.Beams;

% Get all constrained degrees of freedom
constrainedDof = false(length(nodeNumbers),6);
constrainedNodes = nan(1,length(boundaryConditions));
for idx = 1:length(boundaryConditions)
    bc = boundaryConditions(idx);
    isConstrained = ~isnan(bc.getAllValues);
    nodeIdx = find(nodeNumbers == bc.OnNode);
    if isempty(nodeIdx)
        error('Boundary condition on unknown node.');
    end
    constrainedDof(nodeIdx,:) = isConstrained;
    constrainedNodes(idx) = bc.OnNode;
end

model = aswe.FemModel.empty;
nLoadCases = length(self.LoadCases);
for mIdx = 1:nLoadCases
    loads = self.createLoads(mIdx);

    % Remove all loads on constained degrees of freedom
    allDof = aswe.ForceMoment.getAllDof;
    removeLoad = false(size(loads));
    for idx = 1:length(loads)
        % check if nodes have a constraint
        nodes = loads(idx).OnNode;
        if any(ismember(constrainedNodes,[nodes.Id]))
            forcesMoments = loads(idx).getAllValues;
            
            if isempty(forcesMoments)
                continue
            end
            
            isConstrained = constrainedDof(ismember(nodeNumbers,[nodes.Id]),:);
            % set all contrained dofs to nan
            forcesMoments(isConstrained) = nan;
            % if no load is left remove the object, else set to empty
            if all(isnan(forcesMoments))
                removeLoad(idx) = true;
            else
                for jdx = 1:size(forcesMoments,2)
                    if all(isnan(forcesMoments(:,jdx)))
                        loads(idx).(allDof{jdx}) = [];
                    else
                        values = forcesMoments(:,jdx);
                        values(isnan(values)) = 0;
                        loads(idx).(allDof{jdx}) = values;
                    end
                end
            end
        end
    end
    loads = loads(~removeLoad);
    model(mIdx) = aswe.FemModel('Elements',beams,...
        'BoundaryConditions',[boundaryConditions loads]);
end
end

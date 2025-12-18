function [loads, deformations] = solve(self)
%SOLVE Solve the FEM model

% prepare model
self.prepare;

% Get problem matrix and RHS vector
[k, rhsVec] = self.applyBoundaryConditions;

% Temporarily suppress singular matrix warnings
warningStruct = warning('off', 'MATLAB:singularMatrix');
warningStruct(2) = warning('off', 'MATLAB:nearlySingularMatrix');
restoreWarnings = onCleanup(@() warning(warningStruct)); % This will set the warnings back on

% Solve
deformations = k\rhsVec;

% Handle warnings
[~, wId] = lastwarn;
if any(strcmp(wId, {'MATLAB:singularMatrix','MATLAB:nearlySingularMatrix'}))
    warning('Initiator:underconstrained',...
        'Model is under-constrained, check the boundary conditions.');
end

% Substitute back in original stiffness matrix to get loads
loads = self.StiffnessMatrix * deformations;

% make full vectors
loads = full(loads);
deformations = full(deformations);

end

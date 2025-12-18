function ConstraintForces = getConstraintForces(Model)

ConstraintForces = [];
ConstraintForces = cat(1,ConstraintForces,-1*Model.GlobalLoads(1,:)-[Model.ExtForces(1,:) Model.ExtMoments(1,:)]);
ConstraintForces = cat(1,ConstraintForces,-1*Model.GlobalLoads(end,:)-[Model.ExtForces(end,:) Model.ExtMoments(end,:)]);
end

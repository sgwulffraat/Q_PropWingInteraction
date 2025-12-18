function forces = calculateShearForces(self)
booms = self.calculateBoomForces;
xForce = self.Forces(1) - sum(booms(:,1));
yForce = self.Forces(2) - sum(booms(:,2));
forces = [xForce yForce];
end
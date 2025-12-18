function qs = calculateShearFlows(self)
sc = self.ShearCentre;
x = [self.Booms.x] - sc(1);
y = [self.Booms.y] - sc(2);
idx = 1:length(self.Walls)-1; % cut open last wall

externalForces = self.Forces(1:2);
shearForces = self.calculateShearForces;

% Megson p. 569, eq 20.11
qb = -(fliplr(self.SecondAreaMoment)\fliplr(shearForces)')' * ...
    [cumsum([self.Booms(idx).area].*x(idx));...
    cumsum([self.Booms(idx).area].*y(idx))];

shearArm = sc - self.ForcesPosition;
boomForces = self.calculateBoomForces;

sweptAreas = cellfun(@(booms) ...
    polyarea([0 x(booms)], [0 y(booms)]),...
    {self.Walls(idx).booms});

% Megson p. 589, eq 21.16
qs0 = 1/(2*self.SectionArea) * (...
    externalForces(1)*shearArm(2) + sum(boomForces(:,1)'.*y) - ...
    externalForces(2)*shearArm(1) - sum(boomForces(:,2)'.*x) - ...
    sum(2*sweptAreas .* qb));

qTorque = self.Moments(3)/(2*self.SectionArea);
qs = [qb 0] + qs0 + qTorque;
end

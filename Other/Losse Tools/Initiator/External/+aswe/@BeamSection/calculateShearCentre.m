function sc = calculateShearCentre(self)
c = self.Centroid;
x = [self.Booms.x] - c(1);
y = [self.Booms.y] - c(2);

sweptAreas = cellfun(@(booms) ...
    polyarea([0 x(booms)], [0 y(booms)]),...
    {self.Walls.booms});
wallLengths = self.WallLengths;

% Unit force in X direction
qb = -(fliplr(self.SecondAreaMoment)\[0;1])' * ...
    [cumsum([self.Booms.area].*x);...
    cumsum([self.Booms.area].*y)];
qs0 = -sum(qb.*wallLengths)/sum(wallLengths);
eta = sum((qb + qs0).*sweptAreas);

% Unit force in -Y direction
qb = -(fliplr(self.SecondAreaMoment)\[-1;0])' * ...
    [cumsum([self.Booms.area].*x);...
    cumsum([self.Booms.area].*y)];
qs0 = -sum(qb.*wallLengths)/sum(wallLengths);
xsi = sum((qb + qs0).*sweptAreas);

sc = c + [xsi eta];

end

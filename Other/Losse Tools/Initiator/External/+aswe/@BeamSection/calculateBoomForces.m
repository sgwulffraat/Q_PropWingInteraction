function forces = calculateBoomForces(self)
c = self.Centroid;
x = [self.Booms.x] - c(1);
y = [self.Booms.y] - c(2);

% Megson p. 464
momentStresses = (fliplr(self.SecondAreaMoment)\self.Moments(1:2)')'*[x;y];
totalBoomArea = sum([self.Booms.area]);
axialStresses = momentStresses + self.Forces(3)/totalBoomArea;
zForces = axialStresses .* [self.Booms.area];
boomDirs = self.BoomDirections;
xForces = zForces .* boomDirs(:,1)';
yForces = zForces .* boomDirs(:,2)';
forces = [xForces' yForces' zForces'];
end

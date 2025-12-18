function calculateMass(self)

self.mBoomMasses = [self.Booms.area] .* [self.Booms.density];
self.mWallMasses = [self.Walls.thickness] .* self.WallLengths .* [self.Walls.density];

end

function booms = createBooms(self)
self.check;

nPositions = self.BeamCount+1;
eta = linspace(0,1,nPositions);

nUpperBooms = size(self.UpperBoomAreas,2);
nLowerBooms = size(self.LowerBoomAreas,2);
nBooms = nUpperBooms + nLowerBooms;

boomLocs = [self.WingboxPoints(1).Location;self.WingboxPoints(2).Location];
sectionBoomXLocs = reshape(boomLocs(:,1),[],2)';
sectionBoomZLocs = reshape(boomLocs(:,3),[],2)';

% calculate intermediate points
boomEndPointX = interp1([0;1],sectionBoomXLocs,eta);
boomEndPointZ = interp1([0;1],sectionBoomZLocs,eta);

% booms are defined between the enpoints
localBoomXLocations = boomEndPointX(1:end-1,:) + diff(boomEndPointX)./2;
localBoomZLocations = boomEndPointZ(1:end-1,:) + diff(boomEndPointZ)./2;

positionedPoints = [self.WingboxPoints.Positioned];
boomVectors = normalizeVector3d(positionedPoints(2).Location-positionedPoints(1).Location);

nBeams = numel(self.FrontSparThickness);
dxdz = zeros(nBeams,nBooms);
dydz = zeros(nBeams,nBooms);

for idx = 1:nBeams
    dxdz(idx,:) = dot(boomVectors,repmat(self.BeamXAxes(idx,:),size(boomVectors,1),1),2);
    dydz(idx,:) = dot(boomVectors,repmat(self.BeamYAxes(idx,:),size(boomVectors,1),1),2);
end

boomAreas = [self.LowerBoomAreas fliplr(self.UpperBoomAreas)];

booms = struct.empty;
for idx = 1:nBeams
    for jdx = 1:nBooms
        booms(idx,jdx).x = localBoomXLocations(idx,jdx);
        booms(idx,jdx).y = localBoomZLocations(idx,jdx);
        booms(idx,jdx).area = boomAreas(idx,jdx);
        booms(idx,jdx).dxdz = dxdz(idx,jdx);
        booms(idx,jdx).dydz = dydz(idx,jdx);
        booms(idx,jdx).density = self.BoomDensity;
    end
end
end

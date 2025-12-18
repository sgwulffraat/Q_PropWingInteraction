function locations = getNodeLocations(self)
self.check;

nBeams = self.BeamCount;
nNodes = nBeams+1;
eta = linspace(0,1,nNodes);
beamEta = eta(1:end-1) + diff(eta)./2;

sectionXAxes = vertcat(self.Sections.XAxis);
sectionZAxes = vertcat(self.Sections.ZAxis);

beamXAxes = interp1([0 1],sectionXAxes,beamEta);
beamYAxes = interp1([0 1],sectionZAxes,beamEta);

self.mBeamXAxes = beamXAxes;
self.mBeamYAxes = beamYAxes;

centroids = zeros(nBeams,3);
for sIdx = 1:nBeams
    T = I3.Vector2dcm(beamXAxes(sIdx,:), beamYAxes(sIdx,:));
    centroids(sIdx,:) = (T.' * [self.BeamSections(sIdx).Centroid 0 ]')';
end

if numel(beamEta) > 1
    locations = self.LeLocations + interp1(beamEta,centroids,eta,'linear','extrap');
else
    locations = self.LeLocations + centroids;
end
end

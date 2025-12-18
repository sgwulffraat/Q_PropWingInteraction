function beams = createBeamSections(self)
nBeams = numel(self.FrontSparThickness);
beams = aswe.BeamSection.empty;
for idx = 1:nBeams
    beams(idx) = aswe.BeamSection('Booms',self.Booms(idx,:),'Walls',self.Skins(idx,:));
end
end
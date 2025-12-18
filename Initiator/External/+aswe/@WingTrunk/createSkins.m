function skins = createSkins(self)
self.check;

nUpperBooms = size(self.UpperBoomAreas,2);
nLowerBooms = size(self.LowerBoomAreas,2);
nBooms = nUpperBooms + nLowerBooms;
boomNums = [1:nBooms 1];

skins = struct.empty;
for idx = 1:self.BeamCount
    thicknesses = [self.LowerSkinThicknesses(idx,:)...
        self.RearSparThickness(idx,:)...
        fliplr(self.UpperSkinThicknesses(idx,:))...
        self.FrontSparThickness(idx,:)];
    for jdx = 1:nBooms
        skins(idx,jdx).booms = boomNums(jdx:jdx+1);
        skins(idx,jdx).thickness = thicknesses(jdx);
        skins(idx,jdx).density = self.SkinDensity;
    end
end
end
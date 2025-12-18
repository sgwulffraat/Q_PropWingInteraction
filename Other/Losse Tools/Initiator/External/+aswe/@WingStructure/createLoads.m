function femLoads = createLoads(self, caseIndex)

femLoads = aswe.ForceMoment.empty;
caseLoads = self.LoadCases(caseIndex).loads;

if ~self.EnableStructureLoads
    mask = arrayfun(@(obj) ~isa(obj, 'aswe.StructureLoad'), caseLoads);
    caseLoads = caseLoads(mask);
end

nFemLoads = 0;
for idx = 1:length(caseLoads)
    cLoad = caseLoads(idx);
    surfaceNodes = self.getSurfaceNodes(cLoad.Surface);
    nodalLoads = cLoad.calculateNodalLoads(surfaceNodes);
    nLoads = length(nodalLoads);
    femLoads(nFemLoads+1:nFemLoads+nLoads) = nodalLoads;
    nFemLoads = nFemLoads + nLoads;
end

end

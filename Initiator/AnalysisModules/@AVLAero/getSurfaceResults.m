function result = getSurfaceResults(self, mach, alpha, elevator)

machs = self.CaseData.Mach;
alphas = self.CaseData.Alpha;
elevators = self.CaseData.Elevator;

result = struct;
surfaceNames = fieldnames(self.SurfaceForces);
for sIdx = 1:length(surfaceNames)
    sName = surfaceNames{sIdx};
    result.(sName) = struct;
    varNames = fieldnames(self.SurfaceForces.(sName));
    for vIdx = 1:length(varNames)
        vName = varNames{vIdx};
        vInterp = griddedInterpolant(machs, alphas, elevators, self.SurfaceForces.(sName).(vName));
        result.(sName).(vName) = vInterp(mach, alpha, elevator);
    end
end

end
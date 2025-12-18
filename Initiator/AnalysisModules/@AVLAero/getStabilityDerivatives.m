function result = getStabilityDerivatives(self, mach, alpha, elevator)

machs = self.CaseData.Mach;
alphas = self.CaseData.Alpha;
elevators = self.CaseData.Elevator;

allNames = fieldnames(self.StabilityDerivatives);
result = struct;
for fIdx = 1:length(allNames)
    fName = allNames{fIdx};
    stInterp = griddedInterpolant(machs, alphas, elevators, self.StabilityDerivatives.(fName));
    result.(fName) = stInterp(mach, alpha, elevator);
end

end
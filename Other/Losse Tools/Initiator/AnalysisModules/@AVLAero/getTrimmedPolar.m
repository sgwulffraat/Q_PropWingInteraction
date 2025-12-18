function polar = getTrimmedPolar(self, mach, alphas, deltaCm)

if nargin < 4
    deltaCm = 0;
end

cLInterp = griddedInterpolant(self.CaseData.Mach, self.CaseData.Alpha, self.CaseData.Elevator, self.Totals.CLtot, 'makima');
cDInterp = griddedInterpolant(self.CaseData.Mach, self.CaseData.Alpha, self.CaseData.Elevator, self.Totals.CDtot, 'makima');
cMInterp = griddedInterpolant(self.CaseData.Mach, self.CaseData.Alpha, self.CaseData.Elevator, self.Totals.Cmtot, 'makima');

elevators = zeros(size(alphas));
for i = 1:length(alphas)
    elevators(i) = fzero(@(e) cMInterp(mach, alphas(i), e) + deltaCm, 0);
end

machs = ones(size(alphas))*mach;
polar.Alpha = alphas;
polar.CL = cLInterp(machs, alphas, elevators);
polar.CD = cDInterp(machs, alphas, elevators);
polar.elevator = elevators;

end
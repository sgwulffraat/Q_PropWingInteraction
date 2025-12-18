function stripForces = getStripForces(self, mach, alpha, elevator)

machs = self.CaseData.Mach;
alphas = self.CaseData.Alpha;
elevators = self.CaseData.Elevator;

yData = self.StripForces.Y;
chordData = self.StripForces.Chord;
areaData = self.StripForces.Area;
ClData = self.StripForces.Cl;
CdData = self.StripForces.Cd;
CmData = self.StripForces.Cm;

names = fieldnames(yData);

stripForces = struct;
for nIdx = 1:length(names)
    cName = names{nIdx};
    dataSize = length(self.StripForces.Y.(cName));
    cl = zeros(dataSize, 1);
    cd = zeros(dataSize, 1);
    cm = zeros(dataSize, 1);
    for idx = 1:dataSize
        clInterp = griddedInterpolant(machs, alphas, elevators, ...
            getValues(ClData, cName, idx));
        cdInterp = griddedInterpolant(machs, alphas, elevators, ...
            getValues(CdData, cName, idx));
        cmInterp = griddedInterpolant(machs, alphas, elevators, ...
            getValues(CmData, cName, idx));
        cl(idx) = clInterp(mach, alpha, elevator);
        cd(idx) = cdInterp(mach, alpha, elevator);
        cm(idx) = cmInterp(mach, alpha, elevator);
    end
    stripForces.(cName) = struct;
    stripForces.(cName).y = yData.(cName);
    stripForces.(cName).chord = chordData.(cName);
    stripForces.(cName).area = areaData.(cName);
    stripForces.(cName).cl = cl;
    stripForces.(cName).cd = cd;
    stripForces.(cName).cm = cm;
end

end

function vals = getValues(data, name, idx)

allVals = [data.(name)];
vals = reshape(allVals(idx,:), size(data));

end
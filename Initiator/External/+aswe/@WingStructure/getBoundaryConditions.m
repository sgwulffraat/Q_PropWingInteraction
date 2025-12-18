function bcs = getBoundaryConditions(self)
sectionNodeNumbers = self.SectionNodeNumbers;
sections = self.Sections;
bcs = aswe.BoundaryCondition.empty;
nextBcIdx = 1;
for idx = 1:length(sections)
    if ~isempty(sections(idx).Constraint)
        bc = sections(idx).Constraint;
        bc.OnNode = sectionNodeNumbers(idx);
        bcs(nextBcIdx) = bc;
        nextBcIdx = nextBcIdx+1;
    end
end
end

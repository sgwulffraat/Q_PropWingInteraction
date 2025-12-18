function collectAirfoilFiles(self, target)

airfoilDir = fullfile('Data','airfoilDB');

nSurfaces = length(self.Geometry.Surfaces);
for i = 1:nSurfaces
    nSections = length(self.Geometry.Surfaces(i).Sections);
    for j = 1:nSections
        if ~isempty(self.Geometry.Surfaces(i).Sections(j).FileName)
            fileName = self.Geometry.Surfaces(i).Sections(j).FileName;
            copyfile(fullfile(airfoilDir, fileName), target);
        end
    end
end
end
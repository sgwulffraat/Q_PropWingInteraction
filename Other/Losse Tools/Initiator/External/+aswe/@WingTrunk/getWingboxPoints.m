function points = getWingboxPoints(self)

nUpperBooms = size(self.UpperBoomAreas,2);
nLowerBooms = size(self.LowerBoomAreas,2);
nBooms = nUpperBooms + nLowerBooms;

% get spar locations
sparLocations = [self.Sections.SparLocations];
frontSpar = arrayfun(@(idx) sparLocations(idx).Location(1,1), 1:2);
rearSpar = arrayfun(@(idx) sparLocations(idx).Location(2,1), 1:2);

% generate x locations of the booms on the sections
upperBoomXLocs1 = linspace(frontSpar(1),rearSpar(1),nUpperBooms);
lowerBoomXLocs1 = linspace(frontSpar(1),rearSpar(1),nLowerBooms);
upperBoomXLocs2 = linspace(frontSpar(2),rearSpar(2),nUpperBooms);
lowerBoomXLocs2 = linspace(frontSpar(2),rearSpar(2),nLowerBooms);

sectionCurves = [self.Sections.SectionCurves];
upper1 = sectionCurves(1).Location;
lower1 = sectionCurves(2).Location;
upper2 = sectionCurves(3).Location;
lower2 = sectionCurves(4).Location;

% calculate z locations of the booms on the sections
upperBoomZLocs1 = interp1(upper1(:,1),upper1(:,3),upperBoomXLocs1);
lowerBoomZLocs1 = interp1(lower1(:,1),lower1(:,3),lowerBoomXLocs1);
upperBoomZLocs2 = interp1(upper2(:,1),upper2(:,3),upperBoomXLocs2);
lowerBoomZLocs2 = interp1(lower2(:,1),lower2(:,3),lowerBoomXLocs2);

% combine upper and lower
sectionBoomXLocs = [lowerBoomXLocs1 fliplr(upperBoomXLocs1);...
    lowerBoomXLocs2 fliplr(upperBoomXLocs2)];
sectionBoomZLocs = [lowerBoomZLocs1 fliplr(upperBoomZLocs1);...
    lowerBoomZLocs2 fliplr(upperBoomZLocs2)];

% calculate direction vectors by using the sections
sectionXAxes = vertcat(self.Sections.XAxis);
sectionZAxes = vertcat(self.Sections.ZAxis);
sectionYAxes = cross(sectionZAxes,sectionXAxes);

points = arrayfun(@(i) I3.Point('Location',...
    [sectionBoomXLocs(i,:)' zeros(nBooms,1) sectionBoomZLocs(i,:)'],...
    'CoordinateSystem', I3.CoordinateSystem.fromVectors(self.Sections(i).LeLocation,...
    sectionXAxes(i,:),sectionYAxes(i,:), 'ChangeTracking', false), 'ChangeTracking', false), 1:2);

end

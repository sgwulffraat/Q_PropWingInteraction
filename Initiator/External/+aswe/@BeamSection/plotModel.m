function plotModel(self, axisHandle, options)
%PLOTMODEL Plots the beam section model

defaultOptions.ShowTitle = true;
defaultOptions.ShowLabels = true;
options = I3.MergeStructs(defaultOptions, options);

colors = colormap('lines');

xBooms = [self.Booms.x];
yBooms = [self.Booms.y];

% Plot the walls
thicknesses = [self.Walls.thickness];
lineThicknesses = thicknesses/max(thicknesses) * 3;

for idx = 1:length(self.Walls)
    x = xBooms(self.Walls(idx).booms);
    y = yBooms(self.Walls(idx).booms);
    line(axisHandle,x,y,'Color', colors(1,:),...
        'LineWidth',lineThicknesses(idx));
    if options.ShowLabels
        text(mean(x),mean(y),['w' num2str(idx)]);
    end
end

% Plot the booms
area = [self.Booms.area];
scatterAreas = area/max(area) * 300;
scatter(axisHandle,xBooms,yBooms,scatterAreas,colors(2,:),'filled');

if options.ShowLabels
    arrayfun(@(x,y,idx) text(x,y,['b' num2str(idx)]),...
        xBooms,yBooms,1:length(xBooms));
end

if options.ShowTitle
    title(axisHandle,['Model: ' num2str(length(self.Booms)) ' booms and ' ...
        num2str(length(self.Walls)) ' walls']);
end

end

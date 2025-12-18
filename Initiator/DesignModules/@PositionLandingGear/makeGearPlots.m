function makeGearPlots(obj,MainGearPart,NoseGearPart)

NGearGroups = numel(MainGearPart) + 1;

% -- create a landing gear footprint plot --
%     only the minumum wheel solution
N = 5;
theta = 0:1/N:2*pi+1/N;
X = zeros(2,length(theta));

figHandle = obj.Controller.getFigure(98);
hold on
for i = 1:NGearGroups
  if i < NGearGroups
    GearPosition = MainGearPart(i).ExtPosition;
    XPositions = MainGearPart(i).XPositions;
    YPositions = MainGearPart(i).YPositions;
    TyreThickness = MainGearPart(i).TyreThickness;
    TyreDiameter = MainGearPart(i).TyreDiameter;
  else
    GearPosition = NoseGearPart.Position;
    XPositions = NoseGearPart.XPositions;
    YPositions = NoseGearPart.YPositions;
    TyreThickness = NoseGearPart.TyreThickness;
    TyreDiameter = NoseGearPart.TyreDiameter;
  end

  for j = 1:numel(XPositions)
    a = TyreDiameter/2;
    b = TyreThickness/2;

    X(1,:) = a*cos(theta); % ellipse eq
    X(2,:) = b*sin(theta);
    X(1,:) = X(1,:) + GearPosition(1) + XPositions(j);
    X(2,:) = X(2,:) + GearPosition(2) + YPositions(j);

    plot(X(1,:),X(2,:))
  end
end

hold off;
axis equal
grid;
PlotTool.addPlot(figHandle,'Gear Footprint',class(obj));

end
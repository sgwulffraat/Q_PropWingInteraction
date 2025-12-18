function [position] = getPosOnLeadingEdge(obj,spanFraction)
%POSONLEADINGEDGE Get X,Y,Z position on leading edge

if abs(spanFraction) > 1
    error('Spanfraction must be < 1!');
end

[X,Y,Z] = obj.outerPoints;

[X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
[X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);

% Ignore winglets
leadingEdgeX = X(1,:);
leadingEdgeY = Y(1,:);
leadingEdgeZ = Z(1,:);

% Interpolate from outer points
span = leadingEdgeY(end) - leadingEdgeY(1);
yPos = abs(spanFraction) * span;
xPos = interp1(leadingEdgeY,leadingEdgeX,yPos);
zPos = interp1(leadingEdgeY,leadingEdgeZ,yPos);

if spanFraction < 0
    yPos = -yPos;
end

[xPos,yPos,zPos] = obj.rotate(xPos,yPos,zPos,obj.Orientation);
[xPos,yPos,zPos] = obj.translate(xPos,yPos,zPos,obj.Position);

position = [xPos' yPos' zPos'];

end


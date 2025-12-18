function [position] = getPosOnTrailingEdge(obj,spanFraction)
%POSONTRAILINGEDGE Get X,Y,Z position on trailing edge

if abs(spanFraction) > 1
    error('Spanfraction must be < 1!');
end

[X,Y,Z] = obj.outerPoints;

[X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
[X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);

% Ignore winglets
trailingEdgeX = X(2,:);
trailingEdgeY = Y(2,:);
trailingEdgeZ = Z(2,:);

% Interpolate from outer points
span = trailingEdgeY(end) - trailingEdgeY(1);
yPos = abs(spanFraction) * span;
xPos = interp1(trailingEdgeY,trailingEdgeX,yPos,'linear','extrap');
zPos = interp1(trailingEdgeY,trailingEdgeZ,yPos,'linear','extrap');

if spanFraction < 0
    yPos = -yPos;
end

[xPos,yPos,zPos] = obj.rotate(xPos,yPos,zPos,obj.Orientation);
[xPos,yPos,zPos] = obj.translate(xPos,yPos,zPos,obj.Position);

position = [xPos' yPos' zPos'];

end


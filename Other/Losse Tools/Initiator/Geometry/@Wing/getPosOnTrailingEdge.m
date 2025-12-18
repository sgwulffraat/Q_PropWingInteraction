function [position] = getPosOnTrailingEdge(obj,spanFraction)
%POSONTRAILINGEDGE Get X,Y,Z position on trailing edge

if abs(spanFraction) > 1
    error('Spanfraction must be < 1!');
end

[X,Y,Z] = obj.outerPoints;

trailingEdge = [X(2,:)' Y(2,:)' Z(2,:)'];

span = sum(sqrt(sum(diff(trailingEdge).^2,2)));
spanFranctions = [0; cumsum(sqrt(sum(diff(trailingEdge).^2,2)))]/span;

pos = interp1(spanFranctions, trailingEdge, abs(spanFraction));
xPos = pos(1); yPos = pos(2); zPos = pos(3);

if spanFraction < 0
    yPos = -yPos;
end

position = [xPos yPos zPos];

end


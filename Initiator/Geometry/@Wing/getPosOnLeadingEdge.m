function [position] = getPosOnLeadingEdge(obj,spanFraction)
%POSONLEADINGEDGE Get X,Y,Z position on leading edge

if abs(spanFraction) > 1
    error('Spanfraction must be < 1!');
end

[X,Y,Z] = obj.outerPoints;

leadingEdge = [X(1,:)' Y(1,:)' Z(1,:)'];

span = sum(sqrt(sum(diff(leadingEdge).^2,2)));
spanFranctions = [0; cumsum(sqrt(sum(diff(leadingEdge).^2,2)))]/span;

pos = interp1(spanFranctions, leadingEdge, abs(spanFraction));
xPos = pos(1); yPos = pos(2); zPos = pos(3);

if spanFraction < 0
    yPos = -yPos;
end

position = [xPos yPos zPos];

end


function [doIntersect] = intersect(G1,G2)
%PARTSINTERSECT checks if parts Intersect and/or touch

if ~isa(G1,'Geometry') || ~isa(G2,'Geometry')
    error('Both objects must be geometry!');
end

overlapFactor = 0.01; % to make sure touching parts are included
overlapMatrix = repmat([(1-overlapFactor) (1+overlapFactor)],2,1);

[X1,Y1,Z1] = G1.getGeometry;
[X2,Y2,Z2] = G2.getGeometry;

minMaxX = [min(X1(:)) max(X1(:)); min(X2(:)) max(X2(:))].*overlapMatrix;
minMaxY = [min(Y1(:)) max(Y1(:)); min(Y2(:)) max(Y2(:))].*overlapMatrix;
minMaxZ = [min(Z1(:)) max(Z1(:)); min(Z2(:)) max(Z2(:))].*overlapMatrix;

intX1 = find((X1>=minMaxX(2,1)) & (X1<=minMaxX(2,2)));
intY1 = find((Y1>=minMaxY(2,1)) & (Y1<=minMaxY(2,2)));
intZ1 = find((Z1>=minMaxZ(2,1)) & (Z1<=minMaxZ(2,2)));

intX2 = find((X2>=minMaxX(1,1)) & (X2<=minMaxX(1,2)));
intY2 = find((Y2>=minMaxY(1,1)) & (Y2<=minMaxY(1,2)));
intZ2 = find((Z2>=minMaxZ(1,1)) & (Z2<=minMaxZ(1,2)));

if isempty(intX1) && isempty(intX2)
    doIntersect = false;
elseif any(intersect(intersect(intX1,intY1),intZ1)) || ...
        any(intersect(intersect(intX2,intY2),intZ2))
    doIntersect = true;
else
    doIntersect = false;
end

end


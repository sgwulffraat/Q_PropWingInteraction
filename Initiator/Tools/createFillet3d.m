function poly = createFillet3d(l1, l2, r, nPoints)
%CREATEFILLET Creates a fillet polyline between two geom3d lines
% Syntax: poly = createFillet3d(l1, l2, r, nPoints)
% l1, l2: geom3d lines, which need to share one endpoint
% r: fillet radius
% nPoints: number of points on polygon
%


% indexes for looking up line start point and length vector
pIdx = 1:3;
vIdx = 4:6;

% all vertices
lineVertices = [l1(pIdx); l1(pIdx) + l1(vIdx);...
    l2(pIdx); l2(pIdx) + l2(vIdx)];

% find duplicate vertex, which will be the fillet corner
[uniqueVertices, ~, uniqueIdx] = uniquetol(lineVertices, 1e-4, 'ByRows', true);
occurence = accumarray(uniqueIdx, 1);
cornerVertex = uniqueVertices(occurence == 2, :);
endVertices = uniqueVertices(occurence == 1, :);
if isempty(cornerVertex)
    error('Lines have no mutual vertex.');
end

% create the baseplane by using the vertices
basePlane = createPlane(uniqueVertices);

% reconstruct lines so they point outwards, regardless of input orientation
l1r = createLine3d(cornerVertex, endVertices(1,:));
l2r = createLine3d(cornerVertex, endVertices(2,:));

% determine fillet angle
vec1 = normalizeVector3d(l1r(vIdx));
vec2 = normalizeVector3d(l2r(vIdx));
cornerAngle = vectorAngle3d(vec1, vec2);

% calculate fillet chord length projected on the lines
a = r * cot(cornerAngle/2);

% calculate the end points of the fillet
filletEnds = [cornerVertex + a*vec1; cornerVertex + a*vec2];

% create planes at the end points using the line vectors as normal
p1 = createPlane(filletEnds(1,:), vec1);
p2 = createPlane(filletEnds(2,:), vec2);

% find fillet centre
centre = intersectThreePlanes(basePlane, p1, p2);

% tranformation matrix from global XY plane to baseplane with origin on centre
T = composeTransforms3d(createRotationVector3d([0 0 1], planeNormal(basePlane)),...
    createTranslation3d(centre));

% transform the fillet starting point back to the XY plane to determine the starting angle
transformedStart = transformPoint3d(filletEnds(1,:), inv(T));
startAngle = cart2pol(transformedStart(1), transformedStart(2));

% the extend of the fillet is 180deg-the corner angle
endAngle = startAngle + (pi-cornerAngle);

% create arc poly
t  = linspace(startAngle, endAngle, nPoints);
x = r * cos(t)';
y = r * sin(t)';
z = zeros(length(t), 1);
polyXY = [x y z];

% place the poly on the baseplane
poly = transformPoint3d(polyXY, T);

end
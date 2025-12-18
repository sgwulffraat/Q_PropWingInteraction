function generate(obj)
%GENERATE Generates the landinggear geometry (currently only the tyres)

n = obj.uGridSize;
a = (obj.TyreDiameter - obj.TyreThickness)/2;
r = obj.TyreThickness/2;

if isempty(obj.XPositions)
    XPositions = repmat((0:(obj.NRows-1))'.*obj.TyreDiameter*1.15,1,obj.NWheelsPerRow);
    XPositions = XPositions - mean(XPositions(:,1));
else
    XPositions = obj.XPositions;
end

if isempty(obj.YPositions)
    YPositions = repmat(((0:(obj.NWheelsPerRow-1)).*obj.TyreThickness*2.5),obj.NRows,1);
    YPositions = YPositions - mean(YPositions(1,:));
else
    YPositions = obj.YPositions;
end

ZPositions = zeros(obj.NRows,obj.NWheelsPerRow);
ZPositions = ZPositions + obj.TyreDiameter/2;

[tyreX,tyreY,tyreZ] = generateTyre(n,r,a);

X = [];
Y = [];
Z = [];

for i = 1:obj.NRows
    for j = 1:obj.NWheelsPerRow
        obj.TyreGeometry(i,j).X = tyreX + XPositions(i,j);
        obj.TyreGeometry(i,j).Y = tyreY + YPositions(i,j);
        obj.TyreGeometry(i,j).Z = tyreZ + ZPositions(i,j);
        X = [X; obj.TyreGeometry(i,j).X];
        Y = [Y; obj.TyreGeometry(i,j).Y];
        Z = [Z; obj.TyreGeometry(i,j).Z];
    end
end

obj.X = X;
obj.Y = Y;
obj.Z = Z;

generate@Part(obj);

end

function [X,Y,Z] = generateTyre(n,r,a)
% based on: http://www.cise.ufl.edu/research/sparse/MATLAB/6thEdition/torus.m
theta = pi * (0:2:2*n)/n;
phi = 2*pi* (0:2:n)'/n;
X = (a + r*cos(phi)) * cos(theta);
Y = r * sin(phi) * ones(size(theta));
Z = (a + r*cos(phi)) * sin(theta);

end


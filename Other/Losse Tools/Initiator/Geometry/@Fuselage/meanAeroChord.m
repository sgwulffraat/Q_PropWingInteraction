function [chord,X,Y,Z] = meanAeroChord(obj)
%MEANAEROCHORD Calculates the length and LE position of the M.A.C.

[X,Y,Z] = obj.outerPoints;
[X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
[X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);

N = size(X,2)-1;

chords = diff(X);
MACs = zeros(1,N);
xLocs = zeros(1,N);
zLocs = zeros(1,N);
areas = zeros(1,N);

for i = 1:N
    cr = chords(i);
    ct = chords(i+1);
    l = Y(1,i+1) - Y(1,i);
    xr = X(1,i);
    xt = X(1,i+1);
    zr = Z(1,i);
    zt = Z(1,i+1);
    
    MACs(i) = (2/3) * (cr^2 + cr*ct + ct^2) / (cr + ct);
    xLocs(i) = (2*cr*xr + cr*xt + ct*xr + 2*ct*xt) / (3*(cr+ct));
    zLocs(i) = (2*cr*zr + cr*zt + ct*zr + 2*ct*zt) / (3*(cr+ct));
    areas(i) = 0.5*l*(cr+ct);
end

chord = sum(MACs.*areas) / sum(areas);
xLE = sum(xLocs.*areas) / sum(areas);
zLE = sum(zLocs.*areas) / sum(areas);
X = [0 chord];
Y = [0 0];
Z = [0 0];

X = X + xLE;
Z = Z + zLE;

[X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
[X,Y,Z] = obj.translate(X,Y,Z,obj.Position);

end


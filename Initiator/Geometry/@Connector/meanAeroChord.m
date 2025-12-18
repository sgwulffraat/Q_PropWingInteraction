function [chord,X,Y,Z] = meanAeroChord(obj)
%MEANAEROCHORD Calculates the length and LE position of the M.A.C.
[~,~,~,WingSurface] = obj.getGeometry;

N = length(WingSurface.Sections)-1;

MACs = zeros(1,N);
xLocs = zeros(1,N);
yLocs = zeros(1,N);
zLocs = zeros(1,N);
areas = zeros(1,N);
twists = zeros(1,N);

for i = 1:N
    cr = WingSurface.Sections(i).Chord;
    ct = WingSurface.Sections(i+1).Chord;
    l = WingSurface.Sections(i+1).Position(2) - ...
        WingSurface.Sections(i).Position(2);
    xr = WingSurface.Sections(i).Position(1);
    xt = WingSurface.Sections(i+1).Position(1);
    zr = WingSurface.Sections(i).Position(3);
    zt = WingSurface.Sections(i+1).Position(3);
    
    MACs(i) = (2/3) * (cr^2 + cr*ct + ct^2) / (cr + ct);
    xLocs(i) = (2*cr*xr + cr*xt + ct*xr + 2*ct*xt) / (3*(cr+ct));
    yLoc = (l/3) * (cr + 2*ct)/(cr+ct);
    yLocs(i) = WingSurface.Sections(i).Position(2) + yLoc;
    zLocs(i) = (2*cr*zr + cr*zt + ct*zr + 2*ct*zt) / (3*(cr+ct));
    areas(i) = 0.5*l*(cr+ct);
    twists(i) = WingSurface.Sections(i).Twist + (yLoc/l) * ...
        (WingSurface.Sections(i+1).Twist - WingSurface.Sections(i).Twist);
end

chord = sum(MACs.*areas) / sum(areas);
xLE = sum(xLocs.*areas) / sum(areas);
yLE = sum(yLocs.*areas) / sum(areas);
zLE = sum(zLocs.*areas) / sum(areas);
twist = sum(twists.*areas) / sum(areas);
X = [0 chord];
Y = [0 0];
Z = [0 0];

% rotate with twist angle around 0.25c point
X = X - 0.25*chord;
[X,Y,Z] = obj.rotate(X,Y,Z,[0 twist 0]);
X = X + 0.25*chord;
X = X + xLE;
if obj.Mirror
    Y = Y - yLE;
else
    Y = Y + yLE;
end
Z = Z + zLE;

[X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
[X,Y,Z] = obj.translate(X,Y,Z,obj.Position);

end


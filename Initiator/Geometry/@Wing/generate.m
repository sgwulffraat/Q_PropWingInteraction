function generate(obj)
%GENERATE Creates wing geometry

%% Place airfoil sections

% Offset between sections along y-axis of the wing
if obj.Symmetric
    dy = [0 diff(obj.SectionPositions)]*obj.Span/2;
else
    dy = [0 diff(obj.SectionPositions)]*obj.Span;
end

dX = cumsum(dy.*[0 tand(obj.SweepsLE)]);
dY = cumsum(dy);
dZ = cumsum(dy.*[0 tand(obj.Dihedrals)]);

[dX,dY,dZ] = Geometry.rotate(dX,dY,dZ,obj.Orientation);
[Xs,Ys,Zs] = Geometry.translate(dX,dY,dZ,obj.Position);

% Positions & Orientation
% Orientation of airfoils is ignored, twist is used instead.
for i = 1:length(obj.Sections);
    obj.Sections(i).Position = [Xs(i),Ys(i),Zs(i)];
    obj.Sections(i).Orientation = obj.Orientation;
    
    % All sections offset from symmetry plane will assumed to be mirrored.
    if obj.Sections(i).Position(2) ~= 0
        obj.Sections(i).Mirror = true;
    end
end

%% Create winglet

if obj.Winglets
    obj.Winglet(1) = obj.addWinglet;
    obj.Winglet(1).Orientation  = obj.Orientation + obj.Winglet(1).Orientation;
    obj.Winglet(1).Position     = obj.Sections(end).Position + obj.Winglet(1).Position;

end

%% Create spars

if ~isempty(obj.SparPositions)
    sparLocations = obj.getSparLocations;
    N = size(sparLocations,2);
    names = arrayfun(@(n) strcat('Spar-',num2str(n)),1:N,'UniformOutput',false);
    for i = 1:N
        SparObject = Spar(names{i},obj.Controller,obj.Sections);
        SparObject.Location = obj.Name;
        SparObject.Position = obj.Position;
        SparObject.Orientation = obj.Orientation;
        SparObject.Symmetric = obj.Symmetric;
        SparObject.Mirror = obj.Mirror;
        SparObject.ChordFractions = sparLocations(:,i)';
        obj.Spars(i) = SparObject;
    end
end

%% Create geometry

Surface = Loft(obj.Controller);

% Load airfoil sections
Surface.Sections = obj.Sections;
Surface.uGrid = obj.uGrid;
Surface.vGrid = obj.vGrid;
Surface.Position = obj.Position;
Surface.Orientation = obj.Orientation;

[X,Y,Z] = Surface.getGeometry; % Global
[X,Y,Z] = Surface.translate(X,Y,Z,-Surface.Position); % Local
[X,Y,Z] = Surface.rotate(X,Y,Z,-Surface.Orientation,true);

if obj.Symmetric
    X = [fliplr(X) X];
    Y = [fliplr(Y) -Y];
    Z = [fliplr(Z) Z];
end

obj.Surface = Surface;

obj.X = X;
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Part(obj);

end


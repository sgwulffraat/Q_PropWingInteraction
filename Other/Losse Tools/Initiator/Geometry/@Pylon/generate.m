function generate(obj)
%GENERATE Creates pylon geometry

%% Determine orientation
% Assuming there is no dihedral, the pylon is a straight line between the
% Position and ParentPoint. Also, no rotation around Y or Z is taken into
% account, only around X (YZ plane). 

obj.Orientation = [atan2d( (obj.ParentPoint(3)-obj.Position(3)), ...
                           (obj.ParentPoint(2)-obj.Position(2)) ), ...
                   0, 0];

%% Place airfoil sections

% Offset between sections along y-axis of the wing
dy = [0 diff(obj.SectionPositions*obj.Span)];

dX = cumsum(dy.*[0 tand(obj.SweepsLE)]);
dY = cumsum(dy);
dZ = zeros(size(dy));

[dX,dY,dZ] = Geometry.rotate(dX,dY,dZ,obj.Orientation);
[Xs,Ys,Zs] = Geometry.translate(dX,dY,dZ,obj.Position);

% Positions & Orientation
% Orientation of airfoils is ignored, twist is used instead.
for i = 1:length(obj.SectionPositions)
    obj.Sections(i).Position = [Xs(i),Ys(i),Zs(i)];
    obj.Sections(i).Orientation = obj.Orientation;
    
    % All sections offset from symmetry plane will assumed to be mirrored.
    if obj.Sections(i).Position(2) ~= 0
        obj.Sections(i).Mirror = true;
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
[X,Y,Z] = Surface.rotate(X,Y,Z,-Surface.Orientation);

obj.Surface = Surface;

obj.X = X;
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Part(obj);

end
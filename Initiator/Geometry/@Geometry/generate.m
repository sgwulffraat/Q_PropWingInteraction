function generate(obj)
%GENERATE Provides surface position and orientation
% Method of the Geometry class

X = obj.X;
Y = obj.Y;
Z = obj.Z;

% Rotate and translate to global coordinates
[X,Y,Z] = obj.rotate(X,Y,Z,obj.Orientation);
[X,Y,Z] = obj.translate(X,Y,Z,obj.Position);

obj.X = X;
obj.Y = Y;
obj.Z = Z;

obj.Generated = true;

end


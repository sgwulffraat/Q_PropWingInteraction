function generate(obj)

% Position of the dorsal fin (origin of local reference frame) is chosen to
% be the intersection of the vertical tail leading with the fuselage surface.

% Draw the triangle of the dorsal fin as a surface with 4 corners, 2 of which overlap.
% The overlapping points are on the local origin.
obj.X = [0 0; obj.ForwardTip(1), obj.BackwardTip(1)];
obj.Y = [0 0; obj.ForwardTip(2), obj.BackwardTip(2)];
obj.Z = [0 0; obj.ForwardTip(3), obj.BackwardTip(3)];

generate@Part(obj)

end

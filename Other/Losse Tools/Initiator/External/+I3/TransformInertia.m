function transI = TransformInertia(originalI,mass,affineTransform)
%TRANSFORMINERTIA Rotates and translates inertia tensor with an affine transform
% Syntax: transI = TransformInertia(originalI,mass,affineTransform)

% check input
if ~all(size(affineTransform) == [4 4])
    error('Invalid transform.');
end

if ~all(size(originalI) == [3 3])
    error('Invalid inertia tensor.');
end

if affineTransform(4,4) ~= 1
    warning('Scaling factor in transform is ignored.');
end

% rotation
rotMatrix = affineTransform(1:3,1:3);
transI = rotMatrix*originalI*rotMatrix';

% translation
transVector = affineTransform(1:3,4);
transI = transI + mass*(dot(transVector,transVector)*eye(3) ...
    - cross(transVector,transVector));

end

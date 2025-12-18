function area = planform(obj,direction)
%PLANFORM Calculates the planform area from and (optional) direction.
% Defaults to Z direction (wing planform)

% Defaulting to top view (3)
if ~exist('direction','var')
    direction = 3;
end

[X,Y,Z] = obj.getGeometry;

dim = size(X);

areas = zeros(3,1);

% Area of a quadrilateral = (1/2)|AC x BD|
% D\---------\C
%   \         \
%   A\---------\B
for i = 1:dim(1)-1
    for j = 1:dim(2)-1
        A = [X(i,j); Y(i,j); Z(i,j)];
        B = [X(i,j+1); Y(i,j+1); Z(i,j+1)];
        C = [X(i+1,j+1); Y(i+1,j+1); Z(i+1,j+1)];
        D = [X(i+1,j); Y(i+1,j); Z(i+1,j)];
        
        K = 0.5*(abs(cross(C-A,D-B)));
        
        areas = areas + K;
    end
end

% Rotate to local coordinates
[areas(1),areas(2),areas(3)] =...
    obj.rotate(areas(1),areas(2),areas(3),-obj.Orientation);

area = abs(areas(direction));

% assuming geometry is closed
area = area/2;

end


function area = surfaceArea(obj,type)
%SURFACEAREA Calculates area of a surface defined by X Y Z mesh
% Method of the Geometry class
% Area of a quadrilateral = (1/2)|AC x BD|
% D\---------\C
%   \         \
%   A\---------\B

[X,Y,Z] = obj.getGeometry;

if nargin > 1
    if strcmp(type,'outer')
        % only determine the outer wetted area of eg. a nacelle
        [~,id] = min(min(X));
        X = X(:,1:id);
        Y = Y(:,1:id);
        Z = Z(:,1:id);
    end
end

area = Geometry.calculateArea(X,Y,Z);
    
 end


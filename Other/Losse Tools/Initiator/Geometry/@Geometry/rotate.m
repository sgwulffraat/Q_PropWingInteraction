function [X,Y,Z] = rotate(X,Y,Z,angles,inv)
%ROTATE Rotates XYZ-data by three angles

if nargin < 5
    inv = false;
end

if ~all(angles == 0) % Do not rotate if all angles are zero
    phi = angles(1);
    theta = angles(2);
    psi = angles(3);
    
    % Setup rotation matrix
    Tx = [1 0 0;0 cosd(phi) -sind(phi);0 sind(phi) cosd(phi)];
    Ty = [cosd(theta) 0 sind(theta);0 1 0;-sind(theta) 0 cosd(theta)];
    Tz = [cosd(psi) -sind(psi) 0;sind(psi) cosd(psi) 0;0 0 1];
    
    if inv
        T = Tz*Ty*Tx;
    else
        T = Tx*Ty*Tz;
    end
    
    % Rotate all points with an arrayfunction to speed up computation
    R = arrayfun(@(x,y,z) T*[x;y;z],X(:),Y(:),Z(:),'UniformOutput',false);
    % Extract X Y Z points
    matShape = size(X);
    X = reshape(cellfun(@(item) item(1), R),matShape(1),matShape(2));
    Y = reshape(cellfun(@(item) item(2), R),matShape(1),matShape(2));
    Z = reshape(cellfun(@(item) item(3), R),matShape(1),matShape(2));
end

end


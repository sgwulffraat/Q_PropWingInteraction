function [V] = getFuelVolume(obj)
%GETFUELVOLUME Calculates the fuelvolume of the wing

if obj.FuelTank.HasTank
    
    [X,Y,Z] = obj.getFuelTankGeometry;
    A = [X(:,1) Y(:,1) Z(:,1)];
    B = [X(:,2) Y(:,2) Z(:,2)];
    C = [X(:,3) Y(:,3) Z(:,3)];
    D = [X(:,4) Y(:,4) Z(:,4)];
    
    V = 0;
    for i = 1:size(A,1)-1
        [~,v] = convhulln([A(i,:);B(i,:);C(i,:);D(i,:);...
            A(i+1,:);B(i+1,:);C(i+1,:);D(i+1,:)]);
        V = V + v;
    end
    
    if obj.Symmetric || obj.Mirror
        V = V * 2;
    end
    
else
    V = 0;
end

end


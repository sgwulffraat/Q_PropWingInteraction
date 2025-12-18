function [V] = getFuelVolume(obj)
%GETFUELVOLUME Calculates the fuelvolume of the fuselage

V=0;
if obj.FuelTank.HasTank
    [X,Y,Z] = obj.getFuelTankGeometry;
    if ~isempty(X) && ~strcmpi(obj.Type,'Oval')
        X = X(1,:);

        A = zeros(length(X),1);
        for n = 1:length(X)
            A(n) = abs(trapz(Z(:,n),Y(:,n)));
        end

        V = trapz(X,A);
    elseif ~isempty(X) && strcmpi(obj.Type,'Oval')
        [~,~,~,~,V] = obj.getFuelTankGeometry;
    end
end

end


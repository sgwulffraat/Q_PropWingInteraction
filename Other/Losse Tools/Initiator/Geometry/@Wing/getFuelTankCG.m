function [CG] = getFuelTankCG(obj)
%GETFUELTANKCG Calculates the CG of the fuel tank

if obj.FuelTank.HasTank
    
    [X,Y,Z] = obj.getFuelTankGeometry;
    [X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
    [X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);
    
    N = size(X,1)-1;
    cg = zeros(N,3);
    v = zeros(N,1);
    for i = 1:N
        x = X(i:i+1,:);
        y = Y(i:i+1,:);
        z = Z(i:i+1,:);
        [~,v(i)] = convhulln([x(:) y(:) z(:)]);
        cg(i,:) = [mean(x(:)) mean(y(:)) mean(z(:))];
    end
    CG = sum(cg.*repmat(v,1,3),1)/sum(v);
    
    if obj.Symmetric
        CG(2) = 0;
    end

    [CG(1),CG(2),CG(3)] = obj.rotate(CG(1),CG(2),CG(3),obj.Orientation);
    [CG(1),CG(2),CG(3)] = obj.translate(CG(1),CG(2),CG(3),obj.Position);
else
    CG = nan(1,3);
end

end


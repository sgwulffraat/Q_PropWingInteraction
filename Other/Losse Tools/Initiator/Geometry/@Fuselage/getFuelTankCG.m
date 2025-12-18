function [CG] = getFuelTankCG(obj)
%GETFUELTANKCG Calculates the CG of the fuselage fuel tank

if obj.FuelTank.HasTank && ~strcmpi(obj.Type,'Oval')
    
    [X,Y,Z] = obj.getFuelTankGeometry;
    [X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
    [X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);

    [M,N] = size(X);
    cg = zeros(N-1,3);
    v = zeros(N-1,1);
    for i = 1:N-1
        x = reshape(X(:,i:i+1),[M*2,1]);
        y = reshape(Y(:,i:i+1),[M*2,1]);
        z = reshape(Z(:,i:i+1),[M*2,1]);
        [~,v(i)] = convhulln([x y z]);
        cg(i,:) = [mean(x) mean(y) mean(z)];
    end
    CG = sum(cg.*repmat(v,1,3),1)/sum(v);
    
    [CG(1),CG(2),CG(3)] = obj.rotate(CG(1),CG(2),CG(3),obj.Orientation);
    [CG(1),CG(2),CG(3)] = obj.translate(CG(1),CG(2),CG(3),obj.Position);

elseif obj.FuelTank.HasTank && strcmpi(obj.Type,'Oval')
    [X,Y,Z] = obj.getFuelTankGeometry;
    X = X(:,1:end-1); Y = Y(:,1:end-1); Z = Z(:,1:end-1);

    [X,Y,Z] = obj.translate(X,Y,Z,-obj.Position);
    [X,Y,Z] = obj.rotate(X,Y,Z,-obj.Orientation);

    N = size(Y,1)-1;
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
    
    CG(2) = 0; % tank on each side of fus (no symetrical property) so y-CG is zero
    
    [CG(1),CG(2),CG(3)] = obj.rotate(CG(1),CG(2),CG(3),obj.Orientation);
    [CG(1),CG(2),CG(3)] = obj.translate(CG(1),CG(2),CG(3),obj.Position);

else
    CG = nan(1,3);
end


end


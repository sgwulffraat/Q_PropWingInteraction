function generate(obj)
%GENERATE Generates the spar geometry

% Get chords of all sections
chords = arrayfun(@(S) S.Chord,obj.ContainingSections);
SparPresent = ~isnan(obj.ChordFractions);
N = length(find(SparPresent));
x = obj.ChordFractions(SparPresent).*chords(SparPresent);

X = zeros(N,2); Y=X; Z=X;
for i = find(SparPresent);
    % Interpolate airfoil section coordinates
    Lower = obj.ContainingSections(i).Lower;
    Upper = obj.ContainingSections(i).Upper;
    zLower = interp1(Lower(:,1),Lower(:,2),x(i),'linear');
    zUpper = interp1(Upper(:,1),Upper(:,2),x(i),'linear');
    
    % Transform from AIRFOIL-local to global coordinates
    [Xr,Yr,Zr] = Geometry.rotate([x(i); x(i)],[0;0],[zLower;zUpper],obj.ContainingSections(i).Orientation);
    [X(i,:),Y(i,:),Z(i,:)] = Geometry.translate(Xr,Yr,Zr,obj.ContainingSections(i).Position);
end

if obj.Symmetric
    X = [flipud(X); X];
    Y = [flipud(Y);-Y];
    Z = [flipud(Z); Z];
else
    X = flipud(X);
    Y = flipud(Y);
    Z = flipud(Z);
end

% if obj.Mirror && ~obj.Symmetric
%     Y = -Y;
% end

% Transform from global to SPAR-local coordinates
[X,Y,Z] = Geometry.translate(X,Y,Z,-obj.Position);
[X,Y,Z] = Geometry.rotate(X,Y,Z,-obj.Orientation);

obj.X = X;
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Part(obj);

end


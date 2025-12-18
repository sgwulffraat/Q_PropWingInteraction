function generate(obj)
%GENERATE Creates lofted surface between sections
% Method of the Loft class

N = length(obj.Sections);
if N < 2
    error('Not enough sections specified!');
end

uGrid = obj.uGridSize;
vGrid = obj.vGridSize;

% Lower bound on grid sizes
if uGrid < 2
    uGrid = 2;
end
if vGrid < 2
    vGrid = 2;
end

N = length(obj.Sections);
Xi = cell(N,1); Yi=Xi; Zi=Xi;
% Get section points from airfoil objects, global coordinates
for i = 1:length(obj.Sections);
    [Xs,Ys,Zs] = obj.Sections(i).getGeometry;
    % Resample with grid size
    [Xi{i},Yi{i},Zi{i}] = Geometry.interpS([Xs,Ys,Zs],uGrid);
end

% Preallocate matrices
Xn = zeros(uGrid+1,vGrid,N-1);
Yn = Xn;
Zn = Xn;

% Interpolate between endpoints for each section
for n = 1:N-1
    Xn(1:uGrid,:,n) = cell2mat(arrayfun(@(x1,x2) linspace(x1,x2,vGrid), ...
        Xi{n},Xi{n+1}, 'UniformOutput',false));
    Yn(1:uGrid,:,n) = cell2mat(arrayfun(@(x1,x2) linspace(x1,x2,vGrid), ...
        Yi{n},Yi{n+1}, 'UniformOutput',false));
    Zn(1:uGrid,:,n) = cell2mat(arrayfun(@(x1,x2) linspace(x1,x2,vGrid), ...
        Zi{n},Zi{n+1}, 'UniformOutput',false));
    
    % If closed, set beginpoint also as last point
    if obj.Closed
        Xn(uGrid+1,:) = Xn(1,:);
        Yn(uGrid+1,:) = Yn(1,:);
        Zn(uGrid+1,:) = Zn(1,:);
    end
end

%  Combine to single surface
X = reshape(Xn,uGrid+1,vGrid*(N-1));
Y = reshape(Yn,uGrid+1,vGrid*(N-1));
Z = reshape(Zn,uGrid+1,vGrid*(N-1));

% Make local coordinates by using first section as origin
[X,Y,Z] = Geometry.translate(X,Y,Z,-obj.Sections(1).Position);
[X,Y,Z] = Geometry.rotate(X,Y,Z,-obj.Sections(1).Orientation,true);

obj.X = X;
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Geometry(obj);

end


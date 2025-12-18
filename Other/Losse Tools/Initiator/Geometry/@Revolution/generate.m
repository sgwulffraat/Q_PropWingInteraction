function generate(obj)
%GENERATE Creates a revolution of an airfoil object, which will be rotated
%over a certain radius

if isempty(obj.RadiusMethod)
    error('Method is not defined!')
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

% Airfoil Data
X0  = obj.Section.Data(:,1);    % [m] 
Y0  = obj.Section.Data(:,2);    % [m]

% Ensure that the right number of datapoints is used to make the airfoil
[XinterpS,YinterpS] = Geometry.interpS([X0,Y0],uGrid*2+1);

% Cylindrical coordinates of revolute
radial = obj.RevolutionRadius + YinterpS;
angular = linspace(0,2*pi,vGrid*5);  

% Create grid
[R,Theta] = meshgrid(radial,angular);

% Set radii properties
obj.Outer = max(R(:));
obj.Inner = min(R(:));
obj.Middle = (obj.Outer+obj.Inner)/2; % Different than RevolutionRadius!

% Transform to cartesian grid
X  = XinterpS;
Y  = R .* cos(Theta);
Z  = R .* sin(Theta); 

obj.X = repmat(X',size(Y,1),1);
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Geometry(obj);

end
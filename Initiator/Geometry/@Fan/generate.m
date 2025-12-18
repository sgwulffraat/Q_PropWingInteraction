function generate(obj)
%GENERATE Creates Fan geometry

if isempty(obj.NoBlades) || isempty(obj.SpinnerDiameter)
    error('%s not fully defined!',obj.Type)
end

% Create wing object
Blade = Wing(obj.BladeName,obj.Controller);

% Define airfoil sections on the blades
if isempty(obj.SectionName)
    airfoilName = obj.Controller.getSetting('DefaultFanAirfoil');
    obj.SectionName = airfoilName;
else
    airfoilName = obj.SectionName;
end
r = obj.RadialPositions;
for i = 1:length(r)
    Blade.Sections(i) = Airfoil(obj.Controller,airfoilName);
    Blade.Sections(i).Chord = obj.ChordDistribution(i)*obj.Diameter/2;
    Blade.Sections(i).Twist = obj.PitchDistribution(i)+obj.BladePitch;
end

% Determine local sweep angle between the blade elements, where it is
% assumed that the quarter chord line has 0deg sweep. 
for i = 1:length(r)-1
    dR(i) = (r(i+1)-r(i))*obj.Diameter/2;
    d025c(i) = 0.25*(obj.ChordDistribution(i)-obj.ChordDistribution(i+1))*obj.Diameter/2; 
    Blade.SweepsLE(i) = tand(d025c(i)/dR(i));
end

% Define the blades (all identical, so only 1 object is needed)
Blade.Type = 'EngineBlade';
Blade.Span = (obj.Diameter-obj.SpinnerDiameter)/2;
Blade.SectionPositions = (r-r(1))/(r(end)-r(1)); % Normalize from 0 to 1
Blade.Dihedrals = zeros(1,length(obj.RadialPositions)-1);

Blade.RootChord = obj.Diameter/2*obj.ChordDistribution(1);

Blade.Symmetric = false; % Otherwise you get a second blade at y=-y

obj.Blade = Blade;

%% Create blade geometry

% First blade is vertically upwards, the next are placed 
% counter-clockwise when seen from positive X (i.e. front of the fan).
angles = 0:(360/obj.NoBlades):(360-360/obj.NoBlades);

% Create initial blade
Blade.Position = obj.SpinnerDiameter/2 * [0, cosd(angles(1)), sind(angles(1))];
Blade.Orientation = [angles(1) 0 0]; 
Blade.uGridSize = 4;
Blade.vGridSize = 2;

[x,y,z] = Blade.getGeometry; % Local (origin is the hub)
[obj.X,obj.Y,obj.Z] = Geometry.translate(x,y,z,obj.Position); % to Global (origin is the aircraft)

% Generate geometry of duplicates
for i = 1:obj.NoBlades
    [xi,yi,zi] = Geometry.rotate(x,y,z,[angles(i) 0 0]);
    [Xi,Yi,Zi] = Geometry.translate(xi,yi,zi,obj.Position);
    
    obj.Blades{i}.X = Xi;
    obj.Blades{i}.Y = Yi;
    obj.Blades{i}.Z = Zi;
end

%% Create hub geometry

angles = (0:(360/(obj.vGridSize-1)):360)';

% Local hub + cone
x = repmat(obj.SpinnerLength * [-2/3, 0, 1, 1],obj.vGridSize,1)-Blade.RootChord/4;
y = obj.SpinnerDiameter/2 * [zeros(obj.vGridSize,1),  cosd(angles), cosd(angles), zeros(obj.vGridSize,1)];
z = obj.SpinnerDiameter/2 * [zeros(obj.vGridSize,1), -sind(angles), -sind(angles), zeros(obj.vGridSize,1)];
% Global (origin is the aircraft)
[x,y,z] = Geometry.rotate(x,y,z,obj.Orientation);
[x,y,z] = Geometry.translate(x,y,z,obj.Position);

obj.Spinner.X = x;
obj.Spinner.Y = y;
obj.Spinner.Z = z;

%% Call superclass method
generate@Part(obj);

end 
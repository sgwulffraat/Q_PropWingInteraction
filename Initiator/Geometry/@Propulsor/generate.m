function generate(obj)
%GENERATE Creates Fan geometry

% Issue: because the fan consists of multiple blades (=wings), the output
% is a cell array of [X,Y,Z] geometries. The Geometry function generate.m
% can not be called to set the Generated field to 'true'.

if isempty(obj.NoBlades) || isempty(obj.SpinnerDiameter)
    error('%s not fully defined!',obj.Type)
end

% Create wing object
BladeName = 'Engine_Blade';
Blade = Wing(BladeName,obj.Controller);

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

angles = 0:(360/obj.NoBlades):(360-360/obj.NoBlades);
X = cell(1,obj.NoBlades); Y = X; Z = X;
for i = 1:obj.NoBlades
    % First blade is vertically upwards, the next are placed 
    % counter-clockwise when seen from positive X (i.e. front of the fan).
    Blade.Orientation = [angles(i) -90 0];
    xShift = 0;
    yShift = obj.SpinnerDiameter/2 * cosd(angles(i));
    yShiftLE = Blade.RootChord/4 * cosd(90-angles(i));
    zShift = obj.SpinnerDiameter/2 * sind(angles(i));
    zShiftLE = -Blade.RootChord/4 * sind(90-angles(i));
    Blade.Position = [xShift,yShift+yShiftLE, zShift+zShiftLE];
    Blade.uGridSize = 4;
    Blade.vGridSize = 2;
    
    % Generated geometry is reset after redefining position/orientation:
    [x,y,z] = Blade.getGeometry; % Local (origin is the hub)
    [x,y,z] = Blade.rotate(x,y,z,obj.Orientation);
    [X{i},Y{i},Z{i}] = Blade.translate(x,y,z,obj.Position); % to Global (origin is the aircraft)
end

%% Create hub geometry

angles = (0:(360/(obj.vGridSize-1)):360)';

% Local hub + cone
x = repmat(obj.SpinnerLength * [-2/3, 0, 1, 1],obj.vGridSize,1)-Blade.RootChord/4;
y = obj.SpinnerDiameter/2 * [zeros(obj.vGridSize,1),  cosd(angles), cosd(angles), zeros(obj.vGridSize,1)];
z = obj.SpinnerDiameter/2 * [zeros(obj.vGridSize,1), -sind(angles), -sind(angles), zeros(obj.vGridSize,1)];
% Global (origin is the aircraft)
[x,y,z] = Geometry.rotate(x,y,z,obj.Orientation);
[X{end+1},Y{end+1},Z{end+1}] = Geometry.translate(x,y,z,obj.Position);

obj.X = X;
obj.Y = Y;
obj.Z = Z;


end 
function generate(obj)
%GENERATE Creates the airfoil geometry
% Method of the Airfoil class

% Load reference airfoil
data = obj.SourceData;
N = length(data(:,1));

% Scale with thickness-to-chord
data(:,2) = data(:,2) * (obj.TcRatio/obj.OriginalTC);

% Scale chord if twisted, default if false (see Airfoil.m)
if obj.ScaleWithTwist
    % Extra chord length due to twist to maintain planform definition.
    data = data*obj.Chord/cosd(obj.Twist);
else
    data = data*obj.Chord;
end

% Rotate with twist, positive is nose up
data(:,1) = data(:,1)-0.25*obj.Chord; % rotate around QC
T = [cosd(obj.Twist) sind(obj.Twist); ...
    -sind(obj.Twist) cosd(obj.Twist)]; % Rotation matrix
for i = 1:N
    data(i,:) = (T*data(i,:)')';
end
data(:,1) = data(:,1)+0.25*obj.Chord; % original LE point as origin of local reference frame

% Store airfoil data
obj.Data = data;
[obj.Upper,obj.Lower] = obj.separateAirfoil(data,obj.SourceData);

% Store geometry in general format
obj.X = data(:,1);
obj.Y = zeros(N,1);
obj.Z = data(:,2);

% Call superclass method
generate@Geometry(obj);

end


% Revised by J.Y. Boersma (2016)
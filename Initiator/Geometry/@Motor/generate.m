function generate(obj)
%GENERATE Creates Motor geometry
%BLI prop, don't model centerbody
if ~(strcmpi(obj.Type,'Electric') && (strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')))
% Create local geometry ( a cylinder )
angles = linspace(0,360,obj.vGridSize)';
X = repmat([0, obj.Length],obj.vGridSize,1);
Y = obj.Diameter/2*[cosd(angles), cosd(angles)];
Z = obj.Diameter/2*[sind(angles), sind(angles)];

obj.X = X;
obj.Y = Y;
obj.Z = Z;

% Call superclass method
generate@Part(obj);
end
end
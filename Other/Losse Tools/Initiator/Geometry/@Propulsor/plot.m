function handle = plot(obj,handle,colour,alpha,edgefactor)
% Plots the individual blades of the Fan class in global coordinates.

[X,Y,Z] = obj.getGeometry;

if ~exist('handle','var')
    handle = figure;
end
if ~exist('color','var')
    colour = [15 15 15]./255; % black
end
if ~exist('alpha','var')
    alpha = 0;
end
if ~exist('edgefactor','var')
    edgefactor = 0.6;
end

% Set current figure
set(0,'currentfigure',handle);

for i = 1:obj.NoBlades+1
    surface(X{i},Y{i},Z{i},...
    'FaceColor','k',...
    'EdgeColor',colour*edgefactor,...
    'FaceAlpha',alpha);
end

end
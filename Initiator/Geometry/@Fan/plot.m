function handle = plot(obj,handle,colour,alpha,edgefactor)
% Plots the individual blades of the Fan class in global coordinates.

obj.getGeometry;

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

% Plot blades
for i = 1:obj.NoBlades
    surface(obj.Blades{i}.X,obj.Blades{i}.Y,obj.Blades{i}.Z,...
    'FaceColor','k',...
    'EdgeColor',colour*edgefactor,...
    'FaceAlpha',alpha);
end

% Plot spinner
surface(obj.Spinner.X,obj.Spinner.Y,obj.Spinner.Z,...
    'FaceColor','k',...
    'EdgeColor',colour*edgefactor,...
    'FaceAlpha',alpha);
end
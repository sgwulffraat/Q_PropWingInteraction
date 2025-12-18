function handle = plot(obj,handle,colour,alpha,edgefactor)
% Plot the Pylon object class in global coordinates.

[X,Y,Z] = obj.getGeometry;

if ~exist('handle','var')
    handle = figure;
end
if ~exist('color','var')
    colour = ones(1,3)*0.9;
    facecolour = colour;
end
if ~exist('alpha','var')
    alpha = 0;
    facecolour = 'none';
end
if ~exist('edgefactor','var')
    edgefactor = 0.6;
end

% Set current figure
set(0,'currentfigure',handle);

surface(X,Y,Z,...
'FaceColor',facecolour,...
'EdgeColor',colour*edgefactor,...
'FaceAlpha',alpha);

end
function handle = plot(obj,handle,colour,alpha,edgefactor)
% Plot the Motor object class in global coordinates.

[X,Y,Z] = obj.getGeometry;

if ~exist('handle','var')
    handle = figure;
end
if ~exist('color','var')
    colour = [110 235 0]/255; % green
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
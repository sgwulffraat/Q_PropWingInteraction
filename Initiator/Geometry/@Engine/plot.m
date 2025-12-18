function handle = plot(obj,handle,colour,alpha,outer,edgefactor)
% Plots the engine components

if ~exist('handle','var')
    handle = figure;
end
if ~exist('colour','var')
    colour = ones(1,3)*0.9;
    facecolour = colour;
else
    facecolour = colour;
end
if ~exist('alpha','var')
    alpha = 0;
    facecolour = 'none';
end
if ~exist('outer','var')
    outer = false;
end
if ~exist('edgefactor','var')
    edgefactor = 0.6;
end

% Set current figure
set(0,'currentfigure',handle);

% Draw the fan
for i=1:length(obj.Fan)
    handle = obj.Fan(i).plot(handle,[],alpha,edgefactor);
end
if ~outer
    for i=1:length(obj.Motor)
        handle = obj.Motor(i).plot(handle,edgefactor);
    end
end

% Draw the nacelle
if ~isempty(obj.Nacelle)
    [X,Y,Z] = obj.Nacelle.getGeometry;

    surface(X,Y,Z,...
    'FaceColor',facecolour,...
    'EdgeColor',colour*edgefactor,...
    'FaceAlpha',alpha);
end

% Draw the center body
if ~isempty(obj.Centerbody)
    [X,Y,Z] = obj.Centerbody.getGeometry;

    surface(X,Y,Z,...
    'FaceColor',facecolour,...
    'EdgeColor',colour*edgefactor,...
    'FaceAlpha',alpha);
end

% Draw the pylon
if ~isempty(obj.Pylon)
    handle = obj.Pylon.plot(handle,colour,alpha,edgefactor);
end

end
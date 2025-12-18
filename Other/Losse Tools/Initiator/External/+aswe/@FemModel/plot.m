function plot(self, varargin)
%PLOT Plot the FEM model

options.PlotType = 'model';
options.Show = true;

options = I3.ProcessArguments(options, varargin{:});

if isfield(options,'Axis')
    ax = options.Axis;
    newFigure = false;
else
    figureHandle = figure;
    ax = axes('Parent',figureHandle);
    newFigure = true;
end

hold(ax, 'on');
switch options.PlotType
    case 'model'
        self.prepare;
        self.plotModel(ax, options);
    case 'deformations'
        modelOptions.ShowNodes = false;
        modelOptions.ShowForces = false;
        modelOptions.ShowLabels = false;
        modelOptions = I3.MergeStructs(modelOptions, options);
        modelOptions.ShowTitle = false; % always hide title
        self.plotModel(ax, modelOptions);
        self.plotDeformations(ax, options);
    otherwise
        error('Unknown PlotType');
end
hold(ax, 'off');

% Set axis properties
if newFigure
    xlabel(ax, 'x');
    ylabel(ax, 'y');
    zlabel(ax ,'z');
    ax.View = [-120 30];
    axis(ax, 'equal');
end
end

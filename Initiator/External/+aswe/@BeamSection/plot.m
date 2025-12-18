function plot(self, varargin)
%PLOT Plot the section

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
        self.plotModel(ax, options)
end
hold(ax, 'off');

if newFigure
    xlabel(ax, 'x');
    ylabel(ax, 'y');
    axis(ax, 'equal');
end

end

%%% Runs Initiator modules
function runModules(obj,varargin)
% do not show figures
vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');

c = obj.Controller;

% use other controller when specified
if ~isempty(varargin)
    c = varargin{1};
end

for i=1:length(obj.Problem.ModuleList)
    c.runModule(obj.Problem.ModuleList{i});
end

close all;

% restore visibility
set(0, 'DefaultFigureVisible', vis);
end
function handle = getFigure(obj,number)
% Handles generation of figures during run-time of the Initiator.

% Get list of existing figures
list = get(0,'Children');

% Get handle of the figure
if ~isempty(list) && ismember(number,[list.Number])
    handle = list(number == [list.Number]);
else
    handle = figure(number);
end

% Make figure current
set(0, 'currentfigure', handle)

% Turn visibility off if required
if ~obj.FiguresVisible && ~ismember(number,obj.FigureExceptions)
    handle.Visible = 'off';
end

end
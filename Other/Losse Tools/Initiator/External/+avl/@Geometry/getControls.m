function [names, controlsDict] = getControls(self)
names = {};
for i = 1:length(self.Surfaces)
    names = [names self.Surfaces(i).getControls];
end

names = unique(names, 'stable');

if nargout == 2
    keys = arrayfun(@(idx) ['d' num2str(idx)],...
        1:length(names), 'UniformOutput', false);
    if ~isempty(keys)
        controlsDict = containers.Map(keys, names);
    else
        controlsDict = containers.Map.empty;
    end
end
end
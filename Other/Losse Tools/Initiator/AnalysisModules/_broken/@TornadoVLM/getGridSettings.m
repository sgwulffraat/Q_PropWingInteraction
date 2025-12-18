function [settings] = getGridSettings(obj)
%GETGRIDSETTINGS Get grid settings from the settings 

fields = {'NX','NY','meshType'};

% Check for part-specific grid settings and write defaults
AllWings = obj.Aircraft.findPart('AllWings');

GridSettings = obj.ModuleInput;

allNames = cellfun(@(P) removeSpaces(P.Name), AllWings, 'UniformOutput',false);

customSettings = ~isempty(fieldnames(GridSettings));

if customSettings
    present = cellfun(@(x) removeSpaces(x.part), GridSettings.GridSetting, 'UniformOutput',false);
    notPresent = ~ismember(allNames,present);
else
    notPresent = ones(1,length(allNames));
end

settings = struct;
for f = 1:length(fields)
    field = fields{f};
    default = obj.Controller.getSetting(strcat('Tornado',field));
    if customSettings
        if iscell(GridSettings.GridSetting);
            for i = 1:length(GridSettings.GridSetting)
                if isfield(GridSettings.GridSetting{i},field)
                    settings.(removeSpaces(GridSettings.GridSetting{i}.part)).(field) = ...
                        GridSettings.GridSetting{i}.(field);
                else
                    settings.(removeSpaces(GridSettings.GridSetting{i}.part)).(field) = default;
                end
            end
        else
            if isfield(GridSettings.GridSetting,field)
                settings.(removeSpaces(GridSettings.GridSetting.part)).(field) = ...
                    GridSettings.GridSetting.(field);
            else
                settings.(removeSpaces(GridSettings.GridSetting.part)).NX = default;
            end
        end
    end
    % write not-mentioned part setting
    for i = 1:length(allNames)
        if notPresent(i)
            settings.(allNames{i}).(field) = default;
        end
    end
end
function UnusedSettings

h = tixiOpenDocument('settings.xml');
allSettings = XMLReader.toStruct(h,'/settings');
tixiCloseDocument(h)
allSettings = allSettings.setting;
allSettings = cellfun(@(s) s.name, allSettings, 'UniformOutput',false);

results = searchAllFiles('getSetting\(',pwd);
usedSettings = unique(getAllSettings(results));

disp('Please check three times before deleting unused settings!');
disp('Can give false positives if settings keys are generated programmatically');
disp(' ');

for i = 1:length(allSettings)
    if ~ismember(allSettings{i},usedSettings)
        disp(allSettings{i});
    end
end

end

function [settings] = getAllSettings(results)

settings = {};

names = fieldnames(results);
for i = 1:length(names)
    if isstruct(results.(names{i}))
        subSettings = getAllSettings(results.(names{i}));
        settings = [settings subSettings];
    elseif iscell(results.(names{i}))
        settings = [settings results.(names{i})];
    end
end

end
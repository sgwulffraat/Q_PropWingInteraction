function list = ListSettings(file)
% Function to list all settings within a file as fields
% within a struct.
%
% Input is the name of the setting file to be analyzed. 

%% Loop through settings and store name
label = 'setting';

% Open document
h = tixiOpenDocument(file);
settingCount = tixiGetNamedChildrenCount(h,'/settings',label);

for i = 1:settingCount
    currentSettingPath = ['/settings/' label '[' num2str(i) ']'];
    settingName = strrep(tixiGetTextElement(h,[currentSettingPath '/name']),' ','');
    settingNameParsed = strrep(strrep(settingName,'-','_'),'.','_');
    list.(settingNameParsed) = true;
end

% Close
tixiCloseDocument(h);


end
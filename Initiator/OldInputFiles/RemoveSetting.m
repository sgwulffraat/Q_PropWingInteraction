function RemoveSetting(settings)
% Function to open all existing setting files and take out
% a specific setting given as input.
%
% Input is a struct with all setting given as a fieldnames of the 
%  input struct. The names have to be identical to the existing
%  settings, including upper/lower case! Content is ignored.
%
% Run this function within the CleanInputFiles directory after 
%  initializing the Initiator (to include the TIXI folder).


%% Verify operation
fprintf('\n')
choice = input('WARNING!!! \nYou are removing settings from all setting files.\nDo you want to continue (true/false)? ');
if isempty(choice)
    fprintf('\nNo response given, nothing removed.\n')
    return
elseif ~choice
    return
end

%% Get all setting files
settingsfiles = ls('*settings_*');
% settingsfiles = ls('*TestSetting*');
filenames = cell(size(settingsfiles,1),1);
for i = 1:size(settingsfiles,1)
    filenames{i} = strrep(settingsfiles(i,:),' ',''); % spaces removed!
end
if isempty(filenames)
    fprintf('No setting files found, check directory.\n')
end

%% Per setting file, find the setting and remove it
FN = fieldnames(settings);
structCreator = FN';
structCreator(2,:) = {0};
found = struct(structCreator{:});
for i = 1:length(filenames)
    removed = 0;
    changed = struct(structCreator{:});
    h = tixiOpenDocument(filenames{i});
    settingCount = tixiGetNamedChildrenCount(h,'/settings','setting');
    
    for j = 1:settingCount
        currentSettingPath = ['/settings/setting[' num2str(j-removed) ']'];
        settingName = strrep(tixiGetTextElement(h,[currentSettingPath '/name']),' ','');
        settingName = strrep(strrep(settingName,'-','_'),'.','_');
        if isfield(settings,settingName)
            tixiRemoveElement(h,currentSettingPath);
            fprintf(['Succesfully removed ' filenames{i} ' <' settingName '>.\n'])
            changed.(settingName) = true;
            found.(settingName) = true;
            removed = removed + 1;
        end
    end
    
    % Save & Close
    tixiSaveDocument(h,filenames{i});
    tixiCloseDocument(h);
    
    % Check for consistency over all files
    for j = 1:length(FN)
        if found.(FN{j}) && ~changed.(FN{j})
            fprintf(['  No setting called ' FN{j} ' found in ' filenames{i} '.\n'])
        end
    end
end

end
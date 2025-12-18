function RenameSetting(settings)
% Function to open all existing setting files and change the
% name of specific settings.
%
% Input is a struct with all setting given as a fieldnames of the 
%  input struct. The names have to be identical to the existing
%  settings, including upper/lower case!
% 
% The value in the field has to be the new name given as a string.
%
% Run this function within the CleanInputFiles directory after 
%  initializing the Initiator (to include the TIXI folder).


%% Verify operation
fprintf('\n')
choice = input('WARNING!!! \nYou are changing settings in all setting files.\nDo you want to continue (true/false)? ');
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
    filenames{i} = strrep(settingsfiles(i,:),' ','');
end
if isempty(filenames)
    fprintf('No setting files found, check directory.\n')
end

%% Check if all fields are strings
FN = fieldnames(settings);
flag = false;
for i = 1:length(settings)
    if ~ischar(settings.(FN{i}))
        warning(['Setting ' FN{i} ' does not contain a string as replacement! Stopping script.'])
        flag = true;
    end
end
if flag
    return
end


%% Per setting file, find the setting and change it
structCreator = FN';
structCreator(2,:) = {0};
found = struct(structCreator{:});
for i = 1:length(filenames)
    changed = struct(structCreator{:});
    h = tixiOpenDocument(filenames{i});
    settingCount = tixiGetNamedChildrenCount(h,'/settings','setting');
    
    for j = 1:settingCount
        currentSettingPath = ['/settings/setting[' num2str(j) ']'];
        settingName = strrep(tixiGetTextElement(h,[currentSettingPath '/name']),' ','');
        settingName = strrep(strrep(settingName,'-','_'),'.','_');
        if isfield(settings,settingName)
            % Remove original field
            tixiRemoveElement(h,[currentSettingPath '/name'])
            % Rewrite name
            tixiAddTextElementAtIndex(h,currentSettingPath,'name',settings.(settingName),1);
            
            fprintf(['Succesfully renamed ' filenames{i} ' <' settingName '> to <' settings.(settingName) '>.\n'])
            changed.(settingName) = true;
            found.(settingName) = true;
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
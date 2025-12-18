function AddSetting(Settings,precedingSetting)
% Function to open all existing setting files and insert
%  a specific setting given as input, after an existing 
%  preceding setting (string). If none is given, the new 
%  setting is placed at the end by default.
%
% The new setting has to be a struct with individual settings
%  given as individual fields within the main struct. The data
%  within a field is converted automatically.
%
% Run this function within the CleanInputFiles directory after 
%  initializing the Initiator (to include the TIXI folder).

if nargin < 2
    precedingSetting = 'QQQQQQQQQQQ';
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

%% Per setting file, find the preceding setting and attach new
for i = 1:length(filenames)
    h = tixiOpenDocument(filenames{i});
    settingCount = tixiGetNamedChildrenCount(h,'/settings','setting');
    Count = tixiGetNumberOfChilds(h,'/settings');
    ChildLocation = Count;  
    
    % Preceding setting's child index j (not /settings/setting index k)
    k = 0;
    found = false;
    duplicate = false;
    for j = 1:Count
        child = tixiGetChildNodeName(h,'/settings',j);
        if strcmpi(child,'setting')
            k = k+1;
            settingName = tixiGetTextElement(h,['/settings/setting[' num2str(k) ']/name']);
            settingName = strrep(strrep(settingName,'-','_'),'.','_');
            if strcmpi(settingName,precedingSetting) && ~found
                SettingLocation = k;
                ChildLocation = j;
                found = true;
            end
            if isfield(Settings,settingName) % Check for duplicates
                fprintf(['Setting <' settingName '> already used in ' filenames{i} '! Change setting name.\n'])
                duplicate = true;
                break
            end
        else
            continue
        end
    end
    if duplicate
        continue
    end
    
    % In case precedingSetting is given but not found
    if nargin > 1 && ~found
        fprintf(['Did not find preceding setting <' precedingSetting '>, writing to end of file.\n'])
    elseif ~found
        SettingLocation = k;
    end
    
    % Place new settings
    list = flip(fieldnames(Settings));
    added = 0;
    for j = 1:length(list);
        name = list{j};
        value = Settings.(name);
        currentSettingPath = ['/settings/setting[' num2str(SettingLocation+added+1) ']'];
        tixiCreateElementAtIndex(h,'/settings','setting',ChildLocation+added+1); % Index for this function also includes comments! So not k!
        tixiAddTextElement(h,currentSettingPath,'name',name);
        
        % Handling of cases (using TIXI routines)
        flag = writeSetting(h,currentSettingPath,value,name);
        if flag
            tixiRemoveElement(h,currentSettingPath)
            continue
        end
        
        added = added + 1;
        fprintf(['Succesfully added in ' filenames{i} ' <' name '> at place ' num2str(ChildLocation+j) '.\n'])
    end
       
    % Save & Close
    tixiSaveDocument(h,filenames{i});
    tixiUIDCheckDuplicates(h);
    tixiCloseDocument(h);
        
end

end
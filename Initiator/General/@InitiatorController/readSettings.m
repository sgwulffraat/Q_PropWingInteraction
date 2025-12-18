function readSettings(obj)

h = tixiOpenDocument(obj.XMLFile);
if tixiCheckAttribute(h,'//settings','source')
    warning('Old settings file used.');
    settingSource = tixiGetTextAttribute(h,'//settings','source');
    tixiCloseDocument(h);
    obj.getLegacySettings(settingSource);
    return
end

obj.Settings = struct;
priorities = struct;
inputSettings = readSettingFile(obj.XMLFile);
for idx = 1:numel(inputSettings)
    name = lower(matlab.lang.makeValidName(inputSettings(idx).name));
    if ~isfield(obj.Settings, name) || ...
            inputSettings(idx).priority < priorities.(name)
        obj.Settings.(name) =...
            inputSettings(idx).value;
        priorities.(name) = inputSettings(idx).priority;
    end
end
end

function settings = readSettingFile(fileName)

h = tixiOpenDocument(fileName);
if tixiCheckElement(h, '/cpacs')
    xmlStruct = XMLReader.toStruct(h,'//initiator/settings');
else
    xmlStruct = XMLReader.toStruct(h,'//settings');
end
tixiCloseDocument(h);

emptyStruct = struct('name',{},'value',{},'priority',{});
includeSettings = emptyStruct;
if isfield(xmlStruct, 'include')
    if ~iscell(xmlStruct.include)
        includes = {xmlStruct.include};
    else
        includes = xmlStruct.include;
    end
    nIncludes = numel(includes);
    priorities = zeros(1,nIncludes);
    for idx = 1:nIncludes
        if (isfield(includes{idx}, 'attributes') && ...
                isfield(includes{idx}.attributes, 'source')) || ...
                isfield(includes{idx}, 'source')
            if isfield(includes{idx}, 'source')
                includeFile = includes{idx}.source;
            else
                includeFile = includes{idx}.attributes.source;
            end
            if isfield(includes{idx}, 'priority')
                priorities(idx) = includes{idx}.priority;
            elseif isfield(includes{idx}, 'attributes') && ...
                    isfield(includes{idx}.attributes, 'priority')
                priorities(idx) = str2double(includes{idx}.attributes.priority);
            end
            if ~exist(includeFile,'file')
                includeFile = fullfile('Settings',includeFile);
                if ~exist(includeFile,'file')
                    error('File %s not found.',includeFile);
                end
            end
            settings = readSettingFile(includeFile);
            settings = arrayfun(@(s) setfield(s, 'priority', priorities(idx)), settings);
            includeSettings = [includeSettings settings];
        end
    end
end

settings=emptyStruct;
if isfield(xmlStruct, 'setting')
    if iscell(xmlStruct.setting)
        settings = [xmlStruct.setting{:}];
    else
        settings = xmlStruct.setting;
    end
    settings = arrayfun(@(s) setfield(s, 'priority', -1), settings);
    
end

remainingSettings = emptyStruct;
fn = fieldnames(xmlStruct);
for i=1:numel(fn)
    if ~strcmp(fn{i}, 'setting') && ~strcmp(fn{i}, 'include')
        setting = struct;
        setting.name = fn{i};
        setting.value = xmlStruct.(fn{i});
        setting.priority = -1;
        remainingSettings = [remainingSettings setting];
    end
end

settings = [settings includeSettings];
settings = [settings remainingSettings];


end
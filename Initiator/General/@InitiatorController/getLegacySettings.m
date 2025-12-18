function getLegacySettings(obj,settingsFile)
%GETLEGACYSETTINGS Copies missing settings from settingsfile to xml file

% Open files with TIXI
independentHandle = tixiOpenDocument(fullfile('Settings','legacy','IndependentSettings.xml'));
programHandle = tixiOpenDocument(fullfile('Settings','legacy','ProgramSettings.xml'));

% Read XML data to structure
independentSettings = XMLReader.toStruct(independentHandle,'/settings');
programSettings = XMLReader.toStruct(programHandle,'/settings');

% Close
tixiCloseDocument(independentHandle);
tixiCloseDocument(programHandle);

% Aircraft-independent file
for i = 1:length(independentSettings.setting)
    s = independentSettings.setting{i};
    obj.Settings.(str2field(s.name)) = s.value;
end
% Initiator program file
for i = 1:length(programSettings.setting)
    s = programSettings.setting{i};
    obj.Settings.(str2field(s.name)) = s.value;
end

% Perform same operations if an input file is given
if ~isempty(settingsFile)
    inputHandle = tixiOpenDocument(obj.XMLFile);
    settingsHandle = tixiOpenDocument(settingsFile);

    inputFileSettings = XMLReader.toStruct(inputHandle,'//settings');
    Settings = XMLReader.toStruct(settingsHandle,'/settings');
    
    tixiCloseDocument(inputHandle);
    tixiCloseDocument(settingsHandle);
    
    % Aircraft-dependent file
    for i = 1:length(Settings.setting)
        s = Settings.setting{i};
        obj.Settings.(str2field(s.name)) = s.value;
    end
    
    % Inputfile settings overwrite all other settings
    if ~isempty(fieldnames(inputFileSettings));
        nI = length(inputFileSettings.setting);
    else
        nI = 0;
    end
    for i = 1:nI
        if nI > 1
            s = inputFileSettings.setting{i};
        else
            s = inputFileSettings.setting;
        end
        obj.Settings.(str2field(s.name)) = s.value;
    end

end
end

function fieldname = str2field(string)
% Makes a string suitable to be used as a struct fieldname.
fieldname = lower(strrep(strrep(string,'-','_'),'.','_'));
end
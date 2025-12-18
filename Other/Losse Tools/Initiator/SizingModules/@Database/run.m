function run(obj)
%RUN Run method of the Database module

%% Get Aircraft Data

UseArtificialDB = obj.Controller.getSetting('UseArtificialDB');
engineParts = obj.Aircraft.findPart('Engine',true);
ACtype = obj.Aircraft.Type;
Etype = cellfun(@(p) {p.Type},engineParts);
dirDB = ['.' filesep 'Data' filesep];
excelName = 'AircraftDB.xls';

ACsheets = {'Bizjets','ConventionalJets','ConventionalProps','BWB'};
Esheets = {'Engines','EnginesProp'};

%% Check database for updates

excelFile = dir([dirDB excelName]);
ACfileName = [ACsheets{1} '.mat'];
renewDB = false;
if exist([dirDB ACfileName],'file')
    ACfile = dir([dirDB, ACfileName]);
    renewedDB = datevec(ACfile.date);
    modifiedDB = datevec(excelFile.date);
    if etime(renewedDB,modifiedDB) < 0 % compare times
        renewDB = true;
    end
else
    renewDB = true;
end

if renewDB
    fprintf([excelName ' was modified, renewing MAT files...\n'])
    generateDB(obj,dirDB,excelName,ACsheets,Esheets)
end

%% Select correct aircraft type

if UseArtificialDB
    % Initiator generated database for this aircraft type.
    try
        fileData = load(['db' ACtype],'DB');
    catch
        error(['No artificial database for aircraft type ' ACtype ' exists!'])
    end
else % Existing reference aircraft of this aircraft type
    if strcmpi(ACtype,'Bizjet')
        fileData = load([ACtype 's'],'DB');
    elseif strcmpi(ACtype,'BlendedWingBody')
        fileData = load('BWB','DB');
    else
        if any(strcmpi(Etype,'TurboProp')) || any(strcmpi(Etype,'DuctedFan'))
            fileData = load('ConventionalProps','DB');
        else
            fileData = load('ConventionalJets','DB');
        end
    end
end

% % determine if aircraft is short or long haul - 6500 km range limit
% Range = arrayfun(@(x) x.Range, data);
% if ~strcmpi(obj.Aircraft.Type,'Bizjet')
%     if obj.Aircraft.Requirements.Range >= 6500
%         idx = find(Range >= 6500);
%     else 
%         idx = find(Range < 6500);
%     end
% else
%     idx = 1:length(Range);
% end
% 
% % only use the reference aircraft of the correct haul
% obj.AircraftData = data(idx,:);

obj.AircraftData = fileData.DB;

%% Get engine data
if any(strcmpi(Etype,'TurboProp')) || any(strcmpi(Etype,'TurboGen')) || any(strcmpi(Etype,'DuctedFan'))
    fileData = load('EnginesProp','DB');
    obj.EngineData = fileData.DB;
else
    fileData = load('Engines','DB');
    obj.EngineData = fileData.DB;
end

%% Load hybrid control parameters
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
%     load(['InputFiles/HybridControlFiles/',obj.Aircraft.Name,'_control.mat']);
%     obj.Aircraft.ConfigurationParameters.ControlParameters = c;
    
    load(['InputFiles/HybridControlFiles/powerTrainEfficiency.mat'])
    obj.Aircraft.PerformanceParameters.Eta = eta;
    
    load('Data/HybridEngineDeck.mat')
    obj.Aircraft.PerformanceParameters.ThrustAltMach = ThrustAltMach;
    obj.Aircraft.PerformanceParameters.PowerAltMach = PowerAltMach;
end

run@SizingModule(obj);

end
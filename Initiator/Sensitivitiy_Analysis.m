%% Sensisity Analsysis
% This script runs a sensitivity analysis, where it will run a complete
% design convergence for each new parameter. 

% NOTE that the parameter itself needs to be a setting in the settings file

% Nick van den Dungen (2016)

%% Set Up

AircraftName        = 'DUUC_loop';                  % Aircraft name

% ParID               = 'CLaDFSfactorDesign';         % Design Parameter
% ParVar              = [1.00 1.50 2.00];         	% Variables of the design parameter

% ParID               = 'PropulsionWeightFactor';     % Design Parameter
% ParVar              = [0.20 1.00 1.20];             % Variables of the design parameter

% ParID               = 'RPM';                        % Design Parameter
% ParVar              = [1200 1500 1700];             % Variables of the design parameter

% ParID               = 'MainWingXPosition';          % Design Parameter
% ParVar              = [0.48 0.50 0.52];             % Variables of the design parameter

ParID               = 'NacelleAspectRatio';
ParVar              = [1.5 2 3];

WorkFlowModule      = 'DesignConvergence';          % Work flow module of the Initiator

SaveInput = 'y';

% Check SaveInput
if SaveInput ~= 'y'
    warning('Files are not saved');
    keyboard
end

%% Results Folder

if SaveInput == 'y'
    % Make a new folder in the results folder, accoarding to the date
    DateTime = datestr(now, 'yyyy-mm-dd HH.MM.SS');
    SaveLoc = strcat(['Results/SensitivityAnalysis/', DateTime, ' ', AircraftName, ' ', WorkFlowModule, ' ', ParID]);
    mkdir(SaveLoc);
end

%% Sensitivity Analsysis Loop

% Settings file
SettingsFile = strcat(['settings_', AircraftName,'.xml']);

for i = 1:length(ParVar);
    
    disp(' ');
    disp(['====== Sensitivity Analysis Run ', num2str(i), ' ======']);
    disp([ParID, ' = ', num2str(ParVar(i))]);
    disp(' ');

    %% Modify setting file    
    
    % Redefine Settings
    Settings.(num2str(ParID)) = ParVar(i);

    h = tixiOpenDocument(strcat(['CleanInputFiles/',SettingsFile]));        % Open file
%     h = tixiOpenDocument(SettingsFile);        % Open file
    settingCount = tixiGetNamedChildrenCount(h,'/settings','setting');      % Coount number of lines
    % Go trough all settings in the file and check if a certain setting
    % needs to be changed
    for j = 1:settingCount
        currentSettingPath = ['/settings/setting[' num2str(j) ']'];
        settingName = strrep(tixiGetTextElement(h,[currentSettingPath '/name']),' ','');
        settingName = strrep(strrep(settingName,'-','_'),'.','_');
        if isfield(Settings,settingName)
            % Remove original field
            tixiRemoveElement(h,[currentSettingPath '/value']);
            % Handling of cases (using TIXI routines)
            flag = writeSetting(h,currentSettingPath,Settings.(settingName),settingName);
            if flag
                continue
            end

            fprintf(['Succesfully modified ' SettingsFile ' <' settingName '>.\n'])
            changed.(settingName) = true;
            found.(settingName) = true;
        end
    end
  
    % Save & Close
    tixiSaveDocument(h,strcat(['CleanInputFiles/',SettingsFile]));
    tixiSaveDocument(h,SettingsFile);
    tixiCloseDocument(h);
    
    %% Run Initiator
    C = rerun(AircraftName ,WorkFlowModule);
    
    %% Results SubFolder
    if SaveInput == 'y'
        % Make a new folder in the results folder, accoarding to the date
        SubSaveLoc = strcat([SaveLoc, '/', ParID, ' = ', num2str(ParVar(i))]);
        mkdir(SubSaveLoc);
    end
    
    %% Store Results 
    if SaveInput == 'y'
        StorePlots(SubSaveLoc);                                                 % Save plots
        save(strcat([SubSaveLoc,'/Converged_', num2str(AircraftName)]), 'C');   % Save Converged_AircraftName.mat in the right folder
    end
end
    
disp(' ');
disp(' ====== Sensitivity Analysis is Done ====== ');
        
  

        
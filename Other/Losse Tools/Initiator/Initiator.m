function Initiator(varargin)
%INITIATOR The Aircraft Initiator

% Usage: >> Initiator xmlFile
% Options: --interactive --silent --help --debug

%% Get everything ready to run

close all

global versionString;

% Version number shown in header, etc.
versionString = '2.10';

% Module which is called when no inputflags are found
defaultRunMode = 'BatchMode';

% Add directories to file path
persistent PATH_IS_SET
if isempty(PATH_IS_SET)
    PATH_IS_SET = false;
end

if ~PATH_IS_SET
    addPaths(pwd);
    PATH_IS_SET = true;
end

%% parse option flags
global interactive debug;

inputList = varargin;

% Show help
if ismember('--help',inputList)
    fprintf('Usage: >> Initiator xmlFile\n\n');
    fprintf('Options:\t--interactive\tInteractive mode\n');
    fprintf('\t\t\t--showfigures\t\tShow figures\n');
    fprintf('\t\t\t--help\t\t\tShow this information\n');
    return
end

if ismember('--gui',inputList)
    runGUI = true;
    inputList = inputList(~ismember(inputList,'--gui'));
else
    runGUI = false;
end

if ismember('--interactive',inputList)
    interactive = true;
    % remove flag from cell
    inputList = inputList(~ismember(inputList,'--interactive'));
else
    interactive = false;
end

if ismember('--debug',inputList)
    debug = true;
    % remove flag from cell
    inputList = inputList(~ismember(inputList,'--debug'));
else
    debug = false;
end

if ismember('--showfigures',inputList)
    showfigures = true;
    % remove flag from cell
    inputList = inputList(~ismember(inputList,'--showfigures'));
else
    showfigures = false;
end

if ismember('--intermediatedata',inputList)
    intermediatedata = true;
    % remove flag from cell
    inputList = inputList(~ismember(inputList,'--intermediatedata'));
else
    intermediatedata = false;
end


% return unknown flags
unkowns = strfind(inputList,'--');
if ~isempty(unkowns) && ~isempty(unkowns{1})
    fprintf('Unkown option(s):');
    for i = 1:length(inputList)
        fprintf(' %s',inputList{i});
    end
    fprintf('\n');
    return
end


%% Start the initiator

% Start screen
disp('===================================================================');
disp(['                 Aircraft Initiator Version ' versionString]);
disp('       Copyright (C) 2018 Delft University of Technology');
disp('              Flight Performance and Propulsion');
disp('        This software comes with ABSOLUTELY NO WARRANTY');
disp('===================================================================');

%Matlab version check -> switch of autoupdate of legend for 2017a (v9.2) and
%higher

if ~verLessThan('matlab', 'R2017a')
    %switch of autoupdate of legend
    set(groot,'defaultLegendAutoUpdate','off');
end

% Check if GUI is used
if runGUI
    NewAircraftGUI()
    return
end

% Check if XML is given as input; if not, ask
if isempty(inputList)
    xmlFile = input('Enter file name I> ','s');
    if isempty(xmlFile)
        return
    end
else
    xmlFile = inputList{1}; 
end

% Check if XML file exists
listing = dir;

filenames = arrayfun(@(i) listing(i).name,1:length(listing),'UniformOutput',false);

if ~ismember(xmlFile,filenames)
    if ~ismember(strcat(xmlFile,'.xml'),filenames)
        fprintf('File "%s" does not exist!\n',xmlFile);
        return
    else
        xmlFile = strcat(xmlFile,'.xml');
    end
end

% Create initiator controller
Controller = InitiatorController(xmlFile);

if ~showfigures
    % Disable automatic plot display
    Controller.FiguresVisible = false;
end

if intermediatedata
    % Write data to XML at end of each module
    Controller.WriteIntermediateData = true;
end

% Select runmode
if interactive
    % Interactive mode
    Controller.runModule('InteractiveMode');
else
    % Default mode
    Controller.runModule(defaultRunMode);
end

clear Controller interactive debug

if ~showfigures
    % Enable automatic plot display again
    set(0,'DefaultFigureVisible','on');
end

end

function addPaths(path)

listings = dir(path);

% only include directories containing .m files and '+', '@' directories
if any(endsWith({listings.name}, '.m')) || ...
        any(contains({listings.name}, '.mex')) || ...
        any(startsWith({listings.name}, {'@', '+'}))
    addpath(path)
end

% filter out private dirs, hidden dirs and MATLAB special dirs
validPaths = [listings.isdir] & ~strcmp({listings.name}, 'private') & ...
    ~startsWith({listings.name}, {'.', '@', '+'}) & ~startsWith({listings.name},'_broken');
if any(validPaths)
    arrayfun(@(p) addPaths(fullfile([path filesep p.name])), listings(validPaths));
end

end

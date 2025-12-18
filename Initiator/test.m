%% Initiator Test script
clockIn = clock;

testpath = mfilename('fullpath');
[testdir, ~, ~] = fileparts(testpath);

%% Edit these lists
genericFiles = {'conventional'...
    'canard'...
    'tsa'...
    'prandtl'...
    'ovalbwb'...
    'ovalhwb'};

refFiles = {'B727-100'...
    'F100'...
    'MD11'...
    'A340'...       % conventional geometry
    'ATR42'...      % high straight wing
    'B777-300ER'... % conventional geometry
    'L1011-1'...      % tri-engine
    'A300B2'...
    'A320-200'...
    'B707-121'...
    'B707-320'...
    'B707-321'...
    'B727-100C'...
    'B737-100'...
    'DC8-55'...
    'DC8-72'...
    'DC9-15'...
    'DC10-10'};

xmlFiles = [genericFiles refFiles];
% xmlFiles = [genericFiles];
% xmlFiles = [{'Prandtl'}];

runModules = {'PerformanceEstimation'};

%% Run tests
restore;
results = nan(1,length(xmlFiles));

set(0,'DefaultFigureVisible','off');

for i = 1:length(xmlFiles)
    cd(testdir)
    C = InitiatorController(strcat(xmlFiles{i},'.xml'));
    fprintf('Current file: %s\n',xmlFiles{i});
    try
        for j = 1:length(runModules);
            C.runModule(runModules{j});
            close all
        end
        results(i) = true;
    catch Exception
        results(i) = false;
        [a,b] = regexp(Exception.stack(1).file,strcat('(?<=(@))\w*'));
        fprintf(2,'Error: %s\nIn module: %s line:%i\n',Exception.message,Exception.stack(1).file(a:b),Exception.stack(1).line);
        
    end
    fprintf('\n\n');
end

for i = 1:length(xmlFiles)
    fprintf('%s: ',xmlFiles{i});
    if results(i)
        fprintf('succeeded\n');
    else
        fprintf('failed\n');
    end
end

set(0,'DefaultFigureVisible','on');

AverageRunTime = sum((clock-clockIn).*[0 0 0 24*60 60 1]/length(xmlFiles));

% clear all
clean;
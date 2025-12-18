function generateArtDB(inputfile)
% Script to generate different input files for the initiator, run them, and
% store the results in a database.
% This database will be used to improve the results of the initial sizing, 
% reducing the computational time needed for the design and optimization of 
% an aircraft. This script is intended to be used for unconventional
% aircraft configurations, for which no databases with existing aircraft
% are  available.
% 
% Author: Arne Slingerland (2013)

%% 

resultsFile = 'genDbResults.mat'; % Name of file with results of the runs (not results of the Initiator)


%% Get Input

% Run function to read specified input file.
InputData = readInput(inputfile);

Variables       = InputData.Variables;          % Struct with variables with min/max
FixedValues     = InputData.FixedValues;        % Struct with fixed values
SamplingOptions = InputData.samplingOptions;    % Struct with sampling options
AcType          = InputData.aircraftType;       % String with Aircraft Type (conventional, bwb, etc..)
WriteDB         = InputData.writeDB;            % Boolean with option to write results from runs to database, for use in future preliminary sizing.
RunInitiator    = InputData.runInitiator;       % Boolean with option to run Initiator. If turned off, input files will be made but not runned. 
WriteReport     = InputData.writeReport;        % Boolean with option to write reports of the generated designs in PDF format
%% Sampling

%  Run function for generating sampling sites
[SamplingPoints, Variables, FixedValues] = sampling(SamplingOptions, Variables, FixedValues);

%% Write input files for Initiator (.xml)

% Run function to write generated sampling sites to .xml input files for 
% the Initiator
FileList = writeInputFiles(SamplingPoints, Variables, FixedValues, AcType);


%% Run Initiator

% Run generated input files
if RunInitiator

    % Turn visibility of figures off
    figVis = get(0, 'DefaultFigureVisible');
    set(0, 'DefaultFigureVisible', 'off');
    
    currDir = cd;           % Get current directory
    
    if WriteDB
        C = InitiatorController(FileList{1});
        dbFile = C.getSetting(['db' AcType]);   % Filename depending on AcType

        % Make copy of previous DB file as back-up
        if exist(dbFile, 'file')
            file_old = [dbFile(1:end-4) '-old.mat'];
            movefile(dbFile, file_old);
        end
    end
    
    % Write copy of previous resultsFile as back-up
    if exist(resultsFile, 'file')
        file_old = [resultsFile(1:end-4) '-old.mat'];
        movefile(resultsFile, file_old);
    end
    
    fprintf('\nRunning Initiator...\n'); 

    % Run the different input files in the initiator
    finished = nan(length(FileList),1);
    errorMess = cell(length(FileList),1);
    runTime = zeros(length(FileList),1);
    save(resultsFile, 'SamplingPoints', 'finished', 'errorMess', 'runTime', 'FileList'); 
    for i=1:length(FileList)
        fprintf('\nCurrent file: %s\n', FileList{i});
        cd(currDir);    % Change back to initial directory, some errors change the working directory
        try
            C = InitiatorController(FileList{i}); 
            timeStart = cputime;
            C.runModule('DesignConvergence');
            timeElapsed = cputime - timeStart;
            if WriteReport
                fprintf('Writing Report..\n');
                C.runModule('ReportWriter');
            end
            finished(i) = true;
            runTime(i) = timeElapsed;                                  
            fprintf('\nFinished: %s\nCPU time: %ds\n', FileList{i}, timeElapsed);
            
            if WriteDB
                fprintf('Writing to database...\n');
                writeToDB(C,dbFile);
            end
            
        catch exception
            [a,b] = regexp(exception.stack(1).file,strcat('(?<=(@))\w*'));
            fprintf(2,'\nError: %s\nIn module: %s line:%i\n',exception.message,exception.stack(1).file(a:b),exception.stack(1).line);
            finished(i) = false;
            errorMess{i} = exception;       % Store error message for debugging.                                   
        end
        save(resultsFile, 'finished', 'errorMess', 'runTime', '-append'); 
        close all;
        clear C;
    end

    % Turn visibility of figures back to initial setting
    set(0, 'DefaultFigureVisible', figVis);
    
    successRate = sum(finished) / length(finished);
    totalTime = sum(runTime);
    avgTime   = totalTime / sum(finished);

    fprintf('\n\n%d of %d (%d%%) runs were successful.\n', sum(finished), length(finished), successRate*100);
    fprintf('Total time for succesful runs: %ds.\n', totalTime);
    fprintf('Average time for successful runs: %ds.\n', avgTime);   
end



%% Play around with data/results....
% 
% 
% [PLM, Range] = deal(ones(length(SamplingPoints),1));
% for i=1:length(SamplingPoints)
%     PLM(i) = SamplingPoints{i}.PayloadMass;
%     Range(i) = SamplingPoints{i}.Range;
% end
% 
% figure()
% scatter(Range,PLM)
% xlim([0 15000])
% ylim([0 100000])
% xlabel('Range [km]')
% ylabel('Payload [kg]')

% [AR,CM] = deal(ones(length(SamplingPoints),1));
% for i=1:length(SamplingPoints)
%     AR(i) = SamplingPoints{i}.WingAspectRatio;
%     CM(i) = SamplingPoints{i}.CruiseMach;
% end
% 
% figure()
% scatter(AR,CM)


% figure()
% plot(Range,PLM, '*')
% xlim([0 15000])
% ylim([0 75000])
% xlabel('Range [km]')
% ylabel('Payload [kg]')
% 
% 
% [PLM_fail, PLM_success, Range_fail, Range_success] = deal([]);
% for i=1:length(SamplingPoints)
%     if finished(i)
%         PLM_success(end+1)   = SamplingPoints{i}.PayloadMass;                   %#ok<AGROW>
%         Range_success(end+1) = SamplingPoints{i}.Range;                         %#ok<AGROW>
%     else
%         PLM_fail(end+1)   = SamplingPoints{i}.PayloadMass;                      %#ok<AGROW>
%         Range_fail(end+1) = SamplingPoints{i}.Range;                            %#ok<AGROW>
%     end
% end
% 
% figure()
% plot(Range_success,PLM_success, 'b*',...
%     Range_fail, PLM_fail, 'r*')
% xlim([0 15000])
% ylim([0 75000])
% xlabel('Range [km]')
% ylabel('Payload [kg]')

% varNames = fieldnames(SamplingPoints{1});
% 
% data = zeros(length(SamplingPoints), length(varNames));
% for i=1:length(SamplingPoints)
%     for j=1:length(varNames)
%         data(i,j) = SamplingPoints{i}.(varNames{j});
%     end
% end
% 
% plot(data(:,1),data(:,2),'*')
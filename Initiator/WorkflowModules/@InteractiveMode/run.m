function run(obj)
%RUN Runs the InteractiveMode

% display information
disp('-----------------------Interactive mode----------------------------');
disp('Type quit to stop the program');
disp('Type help for the help menu and for the available modules');

global versionString debug;

% get module lists
prelimList = fieldnames(obj.Controller.SizingModules);
analysisList = fieldnames(obj.Controller.AnalysisModules);
designList = fieldnames(obj.Controller.DesignModules);
workflowList = fieldnames(obj.Controller.WorkflowModules);

while true
    % Get user input
    s = regexp(input('I> ','s'),' ','split');
    
    % switch by first argument
    switch s{1}
        
        case ''
            % Continue if no input is given
            continue
            
        case 'cls'
            % Clear screen
            clc;
            
        case 'help'
            % get module lists
            
            % Display help information
            disp(['Aircraft Initiator Version ' versionString]);
            disp('===================================================================');
            disp('run           Run a module');
            disp('result        Display module results');
            disp('reset         Resets a module');
            disp('cls           Clear screen');
            disp('save          Save controller to .mat file');
            disp('load          Restore controller from .mat file');
            disp('help          Displays this message');
            disp('quit          Quit the initiator');
            disp('-------------------------------------------------------------------');
            fprintf('\n\n');
            disp('-------------------Preliminary Sizing modules----------------------');
            for i = 1:length(prelimList)
                disp(prelimList{i});
            end
            disp('------------------------Analysis modules---------------------------');
            for i = 1:length(analysisList)
                disp(analysisList{i});
            end
            disp('-------------------------Design modules----------------------------')
            for i = 1:length(designList)
                disp(designList{i});
            end
            disp('------------------------Workflow modules---------------------------');
            for i = 1:length(workflowList)
                disp(workflowList{i});
            end
            
        case 'run'
            if length(s) == 2
                moduleName = s{2};
            else
                moduleName = input('Enter module name I> ','s');
            end
            if ismember(moduleName,[prelimList; analysisList; designList; workflowList])
                obj.Controller.runModule(moduleName);
            else
                disp(['Unkown module: ' moduleName]);
            end
            
        case 'reset'
            if length(s) == 2
                moduleName = s{2};
            else
                moduleName = input('Enter module name I> ','s');
            end
            if ismember(moduleName,[prelimList; analysisList; designList; workflowList])
                obj.Controller.resetModule(moduleName);
            else
                disp(['Unkown module: ' moduleName]);
            end
            
        case 'result'
            if length(s) == 2
                moduleName = s{2};
            else
                moduleName = input('Enter module name I> ','s');
            end
            if ismember(moduleName,[prelimList; designList; analysisList])
                result = obj.Controller.getModuleResults(moduleName);
                varNames = fieldnames(result);
                if isempty(varNames)
                    disp('No results for module available!');
                end
                for i = 1:length(varNames)
                    disp([varNames{i} ':']);
                    disp(result.(varNames{i}));
                end
            else
                disp(['Unkown module: ' moduleName]);
            end
            
        case 'quit'
            break
            
        case 'debug'
            if debug
                keyboard;
            else
                disp(['Unkown command: ' s{1} ' Type help for the help menu']);
            end
            
        case 'save'
            timeStamp = datetime('now','Format','yyyy-MM-dd-HH-mm-ss');
            fileName = [obj.Aircraft.Name ' ' char(timeStamp) '.mat'];
            C = obj.Controller;
            save(fileName, 'C');
            disp(['Saved to ' fileName]);
            
        case 'load'
            while true
                fileName = input('Enter file name I> ','s');
                if exist(fileName,'file')
                    break
                elseif exist([fileName '.mat'],'file')
                    fileName = [fileName '.mat'];
                    break
                end
            end     
            data = load(fileName);
            obj.Controller = data.C;
            
        otherwise
            disp(['Unkown command: ' s{1} ' Type help for the help menu']);
            
    end
end

run@WorkflowModule(obj);

end


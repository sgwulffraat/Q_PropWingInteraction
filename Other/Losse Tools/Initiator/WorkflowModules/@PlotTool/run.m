function run(obj)
%RUN Runs the plottool

global interactive

% get module lists
moduleList = [fieldnames(obj.Controller.SizingModules); ...
    fieldnames(obj.Controller.AnalysisModules); ...
    fieldnames(obj.Controller.DesignModules); ...
    fieldnames(obj.Controller.WorkflowModules)];

if interactive
    
    while true
        s = regexp(input('P> ','s'),' ','split');
        
        % switch by first argument
        switch s{1}
            
            case ''
                % Break if no input is given
                break
                
            case 'cls'
                % Clear screen
                clc;
                
            case 'help'
                % get module lists
                
                % Display help information
                disp('PlotTool');
                disp('===================================================================');
                disp('plot          Plot results for a module');
                disp('save          Save aircraft geometry to a file')
                disp('cls           Clear screen');
                disp('help          Displays this message');
                disp('-------------------------------------------------------------------');
                
            case 'plot'
                if length(s) == 2
                    moduleName = s{2};
                else
                    moduleName = input('Enter module name P> ','s');
                end
                if ismember(moduleName,moduleList)
                    obj.makePlots(moduleName);
                elseif strcmpi(moduleName,'geometry')
                    obj.plotGeometry;
                else
                    disp(['Unkown module: ' moduleName]);
                end
                
            case 'save'
                if length(s) == 2
                    format = s{2};
                else
                    format = input('Enter file-format P> ','s');
                end
                obj.saveGeometry(format);
                
            otherwise
                disp(['Unkown command: ' s{1} ' Type help for the help menu']);
                
        end
        
    end
    
else
    
    if isempty(fieldnames(obj.ModuleInput))
        obj.showMessage('No module input for PlotTool available!');
    end
    
    if isfield(obj.ModuleInput,'plotModules')
        if ~iscell(obj.ModuleInput.plotModules)
            obj.ModuleInput.plotModules = {obj.ModuleInput.plotModules};
        end
        for i = 1:length(obj.ModuleInput.plotModules)
            moduleName = obj.ModuleInput.plotModules{i};
            if ismember(moduleName,moduleList)
                obj.makePlots(moduleName);
            elseif strcmpi(moduleName,'geometry')
                obj.plotGeometry;
            else
                disp(['Unkown module: ' moduleName]);
            end
        end
    end
end

end


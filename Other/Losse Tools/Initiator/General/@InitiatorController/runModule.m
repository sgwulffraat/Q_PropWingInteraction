function runModule(obj, module)
%RUNMODULE Runs a module and handles dependencies

ModuleHandle = obj.getModuleHandle(module);

allDependencies = obj.getAllDependencies(module);

dependencyCount = length(allDependencies);

% sort dependencies (1:SizingModules 2:DesignModules
% 3:AnalysisModules 4:WorkflowModules)
order = {'SizingModule','DesignModule','AnalysisModule','WorkflowModule'};
dependencyList = cell(1,dependencyCount);
n = 1;
for i = 1:4
    for j = 1:dependencyCount
        if isa(obj.getModuleHandle(allDependencies{j}),order{i})
            dependencyList{n} = allDependencies{j};
            n = n + 1;
        end
    end
end

% At first module run, both DesignPhase and AnalysisPhase are false, run
% the XMLReader to read aircraft data
if strcmp(module,'XMLReader')
    obj.FirstRun = false;
end
if obj.FirstRun && ~strcmp(module,'XMLReader')
    obj.FirstRun = false;
    obj.runModule('XMLReader');
end

% If a SizingModule is called and it's not completed, the initiator is set
% to DesignPhase, its dependencies are called the module run method is
% called and it's results are written to XML
if isa(ModuleHandle,'SizingModule')
    if ~ModuleHandle.Completed
        if obj.Aircraft.PreliminarySizingCompleted
%             obj.runModule('XMLWriter');
            obj.Aircraft.PreliminarySizingCompleted = false;
            obj.resetAllModules('AnalysisModules');
            obj.resetAllModules('DesignModules');
        end
        for i = 1:dependencyCount
            obj.runModule(dependencyList{i});
        end
        fprintf('Run: %s...\n', module);
        t0 = clock;
        obj.moduleRunner(ModuleHandle);
		t = etime(clock,t0);
        fprintf('Time elapsed: %4.2fs\n',t);
		%fprintf('Writing results...\n')
        if ~isempty(ModuleHandle.Results)
            obj.writeModuleResults(module);
        end
        
    end
    
    % If a AnalysisModule or DesignModule is called and it's completed it wil do nothing;
    % otherwise, if it's the first AnalysisModule after the DesignPhase and no
    % design is present:
    % (1) the preliminarySizing module is called
    % (2) the aircraft object is cleaned
    % (3) the initialiser module is called to reread everything from XML
    % (4) the analysisphase is set to true
    % (5) the runModule (this function) to recalled
    
elseif isa(ModuleHandle,'AnalysisModule') || isa(ModuleHandle,'DesignModule')
    if ~ModuleHandle.Completed
        for i = 1:dependencyCount
            obj.runModule(dependencyList{i});
        end
%         if ~obj.Aircraft.PreliminarySizingCompleted
%             if obj.Aircraft.checkAllParts
%                 obj.Aircraft.PreliminarySizingCompleted = true;
%                 obj.runModule('XMLWriter');
%             else
%                 error('Preliminary sizing failed!');
%             end
%             
% %             obj.Aircraft.Name = [];
% %             obj.Aircraft.Type = [];
% %             obj.Aircraft.MainPart = [];
% %             obj.Aircraft.Parts = struct;
% %             obj.Aircraft.Requirements = struct;
% %             obj.Aircraft.PerformanceParameters = struct;
% %             obj.Aircraft.ConfigurationParameters = struct;
% %             obj.runModule('XMLReader');
%             obj.runModule(module);
%         else
            % Run runModule for dependencies

            fprintf('Run: %s...\n', module);
            t0 = clock;
            
            % Call run method
            obj.moduleRunner(ModuleHandle);
            t = etime(clock,t0);
            fprintf('Time elapsed: %4.2fs\n',t);
			%fprintf('Writing results...\n')
            % Write module results to XML
            if ~isempty(ModuleHandle.Results)
                obj.writeModuleResults(module);
            end
            
%         end
    end
    % If a workflowmodule is called, its dependencies are called and the run
    % method of the module is started.
elseif isa(ModuleHandle,'WorkflowModule')
    for i = 1:dependencyCount
        obj.runModule(dependencyList{i});
    end
    obj.moduleRunner(ModuleHandle);
end

% Clear mex to avoid memory leak in TIXI
clear mex

end



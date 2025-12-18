%%% Optimisation module
% Author: Pascal Vasseur, 2014
classdef Optimiser < WorkflowModule
    properties
        Debug        = true;   % debug mode
        Results      = struct('Sensitivity',struct,'Optimisation',struct);
        Problem      = struct; % contains problem data
        Options      = struct; % options for sensitivity and optimisation
        Data         = struct; % stores internal data
        ResultsDirectory; % results directory
    end
    
    properties (Constant)
        WorkerFileFormat  = 'optimiser_worker_%s.mat';
    end
    
    properties (Access = protected)
        Modules = struct; % list of all modules
    end

    methods
        function obj = Optimiser(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
            
            % initialize data
            resetOptions(obj);
            resetProblem(obj);
            setModules(obj);
        end
 
        function resetProblem(obj)
            obj.Problem.ObjFcn          = {};
            obj.Problem.AssignFcn       = {};
            obj.Problem.ModuleList      = {'GeometryEstimation','DesignConvergence'}; 
            obj.Problem.ConFcn          = {};
            obj.Problem.Algorithm       = 'genetic';
            obj.Problem.LowerBound      = [];
            obj.Problem.UpperBound      = [];
            obj.Problem.Start           = [];
            obj.Problem.Selected        = [];
            obj.Problem.ObjScaling      = {};
            obj.Problem.DesignVarScaling   = {};
            obj.Problem.Labels.DesignVars  = {};
            obj.Problem.Labels.Objectives  = {};
            obj.Problem.Labels.Constraints = {};
        end
        
        function resetResults(obj) 
            obj.Results.Optimisation = [];
            obj.Results.Sensitivity  = [];
        end
        
        function saveData(obj,varargin)
            if ~isempty(varargin)
                fileName = varargin{1};
            else
                fileName = generateFileName(obj);
            end
            
            filePath = strcat(obj.ResultsDirectory,fileName);
            
            if length(fileName) < 4 || ~strcmpi(fileName(end-3:end),'.mat')
                filePath = strcat(filePath,'.mat');
            end
            
            results = obj.Results;
            problem = obj.Problem;
            options = obj.Options;
            save(filePath,'results','problem','options');
            obj.showMessage(sprintf('Data stored in %s',filePath));
        end
        
        function reset(obj)
            resetOptions(obj);
            resetProblem(obj);
            resetResults(obj);
           
            reset@WorkflowModule(obj);
        end
        
        function delete(obj)
            % perform only for main process
            if isempty(getCurrentTask()) && ~isempty(fieldnames(obj.Data))
                % make sure the matlab pool is closed upon deleting the object
                poolsize = matlabpool('size');
                if poolsize > 0
                    matlabpool close
                end
            end
            delete@handle(obj);
        end
    end
    
    methods (Access=protected)
        function setModules(obj)
            types = {'SizingModules','AnalysisModules'};
            for i=1:length(types)
                type  = types{i};
                moduleNames = fieldnames(obj.Controller.(type));
                for j=1:length(moduleNames);
                    moduleName = moduleNames{j};
                    obj.Modules.(moduleName) = obj.Controller.(type).(moduleName);
                end
            end
        end
        
        function name = generateFileName(obj,varargin)
            ext = 'mat';
            
            if ~isempty(varargin)
                ext = varargin{1};
            end
            
            name = sprintf('%s_%s.%s', ...
                strrep(obj.Controller.XMLFile,'.xml',''), ... % aircraft name
                datestr(now,'yyyymmdd_HHMMSS'),ext);          % timestamp
        end

        function x = unscalevar(obj,xs)
            for i=1:length(xs)
                f = obj.Data.Problem.DesignVarScaling{i};
                if strcmpi(f,'auto')
                    lb = obj.Data.Problem.LowerBound(i);
                    ub = obj.Data.Problem.UpperBound(i);
                    x(i) = 0.5*(xs(i)*(ub - lb) + ub + lb);
                else
                    x(i) = xs(i) / f;
                end
            end
        end
        
        runModules(obj,varargin);
        setDesignVars(obj,c,xdes);
        [o] = getObjValues(obj,c,varargin);
        [match] = findCache(obj,x,varargin);
        [o] = calcObjective(obj,x);
        [c,ceq] = calcConstraints(obj,x);
        collectResults(obj,state,flag);
        createWorkers(obj,parallelWorkers);
        loadProblem(obj);
    end
end
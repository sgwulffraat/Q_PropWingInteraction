classdef InitiatorController < handle
    %CONTROLLER InitiatorController object, main object of the Initiator
    % This object controls all modules of the Initiator
    
    properties
        XMLFile                         % XML file which contains all aircraft data
        Aircraft = Aircraft.empty;      % Aircraft object
        SizingModules = struct;         % Structure containing all Initial Design Modules
        AnalysisModules = struct;       % Structure containing all Analysis Modules
        DesignModules = struct;         % Structure containing all Design Modules
        WorkflowModules = struct;       % Structure containing all Workflow Modules
        Settings = cell.empty;          % Cell array containing all settings
        FiguresVisible = true;          % Boolean to turn all figure's visibility off
        FigureExceptions = 1;           % Figure numbers which always remain visible
        WriteIntermediateData = false;  % Boolean to toggle writing of module results and inputs
        Results = struct;
        Inputs = struct;
    end
    
    properties (Access = private)
        FirstRun = true;
    end
    
    properties (Constant = true, Hidden)
        % Cell array defining the allowed module types
        ModuleTypes = {...
            'SizingModules',...
            'AnalysisModules',...
            'DesignModules',...
            'WorkflowModules'};
    end
    
    methods
        function obj = InitiatorController(inputFile,hybrid)
            % Class creation method
             if nargin > 1
                 %optional input to make a hybrid controller
                 hybridFlag = hybrid;
             else
                 hybridFlag = false;
             end
            
            clear functions  % clear persistent variables
            
            obj.XMLFile = inputFile;
            obj.readSettings;
            obj.Aircraft = Aircraft(obj);
            
            % Add all modules defined in modules.xml
            if hybridFlag
                obj.SizingModules = obj.getModules('sizingModules','modulesHybrid.xml');
                obj.AnalysisModules = obj.getModules('analysisModules','modulesHybrid.xml');
                obj.DesignModules = obj.getModules('designModules','modulesHybrid.xml');
                obj.WorkflowModules = obj.getModules('workflowModules','modulesHybrid.xml');
            else
                obj.SizingModules = obj.getModules('sizingModules','modules.xml');
                obj.AnalysisModules = obj.getModules('analysisModules','modules.xml');
                obj.DesignModules = obj.getModules('designModules','modules.xml');
                obj.WorkflowModules = obj.getModules('workflowModules','modules.xml');
            end
        end
        
        function delete(obj)
            % Class destruction method
            % Close all open xml-files
            tixiCloseAllDocuments;
            % Clear mex files (since libTIXI does not free up memory nicely
            % (BugIssue: http://code.google.com/p/tixi/issues/detail?id=36 )
            clear mex;
            % Call delete method to superclass
            delete@handle(obj);
        end
        
        % settings methods
        readSettings(obj)
        value = getSetting(obj,key)
        setSetting(obj,key,value)
        
        getLegacySettings(obj,settingsFile)
        
        % xml read/writing methods
        input = getModuleInput(obj,module)
        result = getModuleResults(obj,module)
        writeModuleInput(obj,module,input)
        removeModuleInput(obj,module)
        cleanInputOutput(objobj,input,output)
        
        % module handling methods
        runModule(obj,module)
        [ModuleHandle] = getModuleHandle(obj,module)
        resetModule(obj,module)
        resetAllModules(obj,moduleType)
        runAllModules(obj,moduleType)
        
        % Produce figure
        handle = getFigure(obj,nr)
        
    end
    
    % Private methods
    methods (Access = private)
	
        % writes result from module to XML file
        writeModuleResults(obj,module)
        
        % Get modules of a certain type from modules.xml
        moduleStruct = getModules(obj,moduleType,moduleXML)
        
        % Wrapper around run methods to log errors
        moduleRunner(obj,ModuleHandle)
    end
    
    methods (Access = private, Static)
        % Print message to the console
        showMessage(messageString)
    end
    
    methods (Static)
        showFigures(numbers)
    end
    
end


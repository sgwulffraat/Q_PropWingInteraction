classdef Aircraft < handle
%AIRCRAFT Aircraft object, contains all aircraft parts, requirements and
%other parameters
    
    properties
        Name
        Description
        Type
        MainPart % Part at [0 0 0], all other parts are positioned relative to this part
        WeightMethod
        Reference = struct;
        Parts = struct;
        Requirements = struct;
        MissionRequirements = struct;
        PerformanceParameters = struct;
        ConfigurationParameters = struct;
        DesignPhaseCompleted = false;
        PreliminarySizingCompleted = false;
    end
    
    properties (Access = protected)
        Controller = InitiatorController.empty % Handle to the InitiatorController object
    end
    
    methods
        function obj = Aircraft(controllerHandle)
            % Set the handle to the supplied controller
            obj.Controller = controllerHandle;
        end
        
        % Method for adding parts
        addPart(obj,P)
        
        % Method for finding parts
        Parts = findPart(obj,part,makecell)
        
        % Check by attempting to generate all parts
        ok = checkAllParts(obj)
    end
    
end


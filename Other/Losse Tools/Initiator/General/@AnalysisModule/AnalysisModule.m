classdef AnalysisModule < Module
%ANALYSISMODULE Defines the AnalysisModule
% Superclass for all Analysis Modules
% Subclass of the Module class
    
    properties
        Results = struct; % Results structure
        Completed = false; % Boolean
    end
    
    methods
        function obj = AnalysisModule(controllerHandle)
            % Call superclass method
            obj = obj@Module(controllerHandle);
        end
        
        function reset(obj)
            obj.Completed = false;
            % clear results
            obj.Results = struct;
            % Call superclass method
            reset@Module(obj);
        end
        
        function run(obj)
            obj.Completed = true;
        end
    end
end


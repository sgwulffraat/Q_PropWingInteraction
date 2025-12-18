classdef SizingModule < Module
%Sizing Defines the SizingModule
% Superclass for all Sizing Modules
% Subclass of the Module class
    
    properties
        Results = struct; % Results structure
        Completed = false; % Boolean
    end
    
    methods
        function obj = SizingModule(controllerHandle)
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


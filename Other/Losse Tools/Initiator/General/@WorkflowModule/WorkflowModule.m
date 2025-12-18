classdef WorkflowModule < Module
%WORKFLOWMODULE Defines the WorkflowModule
% Superclass for all Workflow Modules
% Subclass of the Module class
    
    methods
        function obj = WorkflowModule(controllerHandle)
            obj = obj@Module(controllerHandle);
        end
    end
end


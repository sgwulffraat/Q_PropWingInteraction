classdef Module < handle
%MODULE Superclass for all modules
    
    properties
        Dependencies = {}; % Cell array of all dependencies
        
        Controller % Handle to controller object (to be filled by creation method)
        Aircraft % Handle to aircraft object (to be filled by creation method)
    end
    
    properties (Dependent = true)
        ModuleInput
    end
    
    properties (Access = protected)
        DefaultModuleInput = struct
    end
    
    properties (Access = private)
        ModuleInputStruct = struct
    end

    methods
        function obj = Module(controllerHandle)
            % Set handles
            obj.Controller = controllerHandle;
            obj.Aircraft = obj.Controller.Aircraft;
        end
        
        % ModuleInput get method
        function moduleInput = get.ModuleInput(obj)
            if isempty(fieldnames(obj.ModuleInputStruct))
                % Merge input from XML and DefaultModuleInput
                xmlInput = obj.Controller.getModuleInput(class(obj));
                defaultInput = obj.DefaultModuleInput;
                obj.ModuleInputStruct = mergeStructs(xmlInput,defaultInput);
            end
            moduleInput = obj.ModuleInputStruct;
        end
        
        % ModuleInput set method
        function set.ModuleInput(obj,moduleInput)
            obj.ModuleInputStruct = mergeStructs(moduleInput,obj.DefaultModuleInput);
        end
        
        % Run & reset methods
        function run(~)
        end
        
        function reset(obj)
            obj.ModuleInputStruct = struct;
        end
    end
    
    methods (Access = protected)
        % Show message to console
        showMessage(obj,messageString)
    end
    
end


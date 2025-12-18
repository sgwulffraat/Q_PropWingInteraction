classdef Part < Geometry
    %PART Basic Part object
    %   Provides basic part functionality for the initiator
    
    properties (SetObservable, GetObservable)
        Name
        Location % Name of part to which it is connected
        ParentUID  % Parent UID to override parent in CPACS
    end
    
    methods
        function obj = Part(name,controllerHandle)
            obj = obj@Geometry(controllerHandle);
            % Check if name is valid
            if ischar(name)
                obj.Name = name;
            else
                error('Invalid Part name!');
            end
            % Location defaults to the MainPart
            obj.Location = obj.Controller.Aircraft.MainPart;
        end
        
    end
end


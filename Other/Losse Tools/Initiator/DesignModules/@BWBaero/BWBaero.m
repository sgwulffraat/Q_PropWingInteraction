classdef BWBaero < DesignModule
    
    properties (Access = public)
        AirfoilCST
        Data
    end
    
    methods
        function obj = BWBaero(controllerHandle)
            obj = obj@DesignModule(controllerHandle);
        end

    end
    
    methods (Static)
        [newAF] = BWBairfoilIntersection(obj,PressShell,pos);
    end
        
end
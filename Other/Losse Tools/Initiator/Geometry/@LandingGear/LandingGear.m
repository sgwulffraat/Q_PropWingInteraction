classdef LandingGear < Part
%LANDINGGEAR Landing gear object
    
    properties (SetObservable, GetObservable)
        Type
        TyreDiameter
        TyreThickness
        Length
        NRows
        NWheelsPerRow
        ExtPosition
        XPositions
        YPositions
    end
    
    properties (Access = private)
        TyreGeometry
    end
    
    methods
        function obj = LandingGear(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.uGridSize = 20;
            obj.vGridSize = 20;
        end
        
        TyreStruct = getTyreGeometry(obj)
        
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


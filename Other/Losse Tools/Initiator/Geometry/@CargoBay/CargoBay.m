classdef CargoBay < Part
    
    properties (SetObservable, GetObservable)
        CargoType
        
        NumContainers
        Locations
        CGs
        ULDs
        
        x
        FloorWidth
        H1Width
        CeilingWidth
        ZCeiling
        ZFloor
        ZH1
        Cargofloor
        FloorArea
        
        Surface
        BulkVolume
        AreaDistribution
    end
                
    methods
        function obj = CargoBay(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
                
        function CGs = get.CGs(obj)
            if obj.NumContainers > 0
                X = obj.Locations(:,1) + obj.CargoType.ULDData.Depth/2;
                Y = obj.Locations(:,2) + obj.CargoType.ULDData.Width0/2;
                Z = obj.Locations(:,3) + obj.CargoType.ULDData.Height0/2;
                CGs = [X Y Z];
            elseif ~isempty(obj.FloorWidth)
                CGs = [calcCG(obj.x, obj.FloorWidth) 0 mean([obj.ZCeiling obj.ZFloor])];
            else
                CGs = [calcCG(obj.x, obj.AreaDistribution) 0 mean(mean(obj.Surface.Z))];
            end
        end
               
        function [ULDs] = getULDs(obj)
            obj.getGeometry;
            ULDs = obj.ULDs;
        end
        
        [M,CG] = calcMass(obj)
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


classdef Cabin < Part
    
    properties (SetObservable, GetObservable)
        x
        w
        FloorWidth
        FloorArea
        CabinHeight

        ClassDistribution
        
        NumPax
        Classes = {}
        Exits
        Windows
        
        PlotGL
        PlotExit
    end
                
    methods
        function obj = Cabin(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
                
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


classdef EmpiricalDragEstimation < AnalysisModule
    %EMPIRICALDRAGESTIMATION
    
    properties
        DataDir
    end
    
    methods
        function obj = EmpiricalDragEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
        
        readData(obj);
    end
    methods (Access = protected)
        camber = getCamberAirfoil(obj, aftsection, file)
    end
    
end
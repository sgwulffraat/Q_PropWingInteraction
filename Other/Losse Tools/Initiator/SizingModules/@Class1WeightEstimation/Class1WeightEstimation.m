classdef Class1WeightEstimation < SizingModule
    %WEIGHTESTIMATION Performs a Class I weight estimation for the
    %preliminary design
     
    properties (Access = private)
        missionConstants = struct;
        MissRes = struct;
        
        MissionCases = struct;
    end
    
    methods
        function obj = Class1WeightEstimation(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
        end
    end
    
    methods (Access = private)
        missionEstimation(obj,missionNumber,OEM)
    end
    
end
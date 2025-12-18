classdef ControlStabilityDerivativeEstimation < AnalysisModule
    % Analyze the handling quality
    methods
        function obj = ControlStabilityDerivativeEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
    
    methods (Access = protected)
        [aero] = getAirfoilProperties(obj,aero)
        [imp,aero] = Imperial(obj)
        [results] = FigRatioFI(obj,imp)
        [results] = FigRatioKvh(obj,imp)
        [results] = FigKW(obj,imp)
        [results] = FigRatioFHF(obj,imp)
        [results] = FigRwf(obj,imp,aero)
        [results] = FigRLS(obj,imp,aero)
        [results] = FigSFC(obj,aero)
        [results] = getSteadyState(obj,aero)
        [results] = CalculateAngleofAttackDerivatives(obj,imp,aero)
        [results] = CalculateSpeedDerivatives(obj,imp,aero)
        [results] = CalculateAngleofSideslipDerivatives(obj,imp,aero)
        [results,aero] = CalculateRollRateDerivatives(obj,imp,aero,Cybeta_vt)
        [results] = CalculatePitchRateDerivatives(obj,imp,aero)
        [results] = CalculateYawRateDerivatives(obj,imp,aero,Cybeta_vt)
        [results] = CalculateAileronControlDerivatives(obj,imp,aero)
        [results] = CalculateElevatorControlDerivatives(obj,imp,aero)
        [results] = CalculateRudderControlDerivatives(obj,imp,aero)
    end
    
    properties (Access = protected)
        imp
        aero
        StabilityDerivatives
        ControlDerivatives
    end
end
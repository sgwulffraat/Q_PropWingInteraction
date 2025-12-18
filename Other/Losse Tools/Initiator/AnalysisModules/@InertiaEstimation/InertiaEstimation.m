classdef InertiaEstimation < AnalysisModule
    % Calculates the inertia of the whole aircraft
    methods
        function obj = InertiaEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
       [results] = getSystemInertia(obj,WeightResults)
       [results] = getOperationalItemsInertia(obj,WeightResults)
       [results] = getFuelInertia(obj,wingPart,fuelMass,aircraftCG)
       [IPax,ICargo] = getPayloadInertia(obj,WeightResults)
    end
end

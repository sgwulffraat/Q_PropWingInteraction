classdef HighLiftDevicesArea < AnalysisModule
% Module to analyze which HLD configuration (for both LE and TE devices)
% offers the best solution for current aircraft configuration to obtain the
% required CL during landing and take-off. Calculations include a safety
% factor of 0.1 on the max lift coefficients of the plain wing
% configuration. 

% Module made by Jan Mariens on January 26, 2013
    
    methods
        function obj = HighLiftDevicesArea(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
end

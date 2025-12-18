classdef DigitalDatcom < AnalysisModule
    % Calculates the inertia of the whole aircraft
    methods
        function obj = DigitalDatcom(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
    methods
        [PHETE, PHETEP, TC] = writeLiftingSurface(obj, LiftingSurface, Xbody, Rbody, Hingelines, fid )
        [XDAT, YUDAT, YLDAT, PHETE, PHETEP, TC] = createAirfoilDAT(obj, airfoil, Hingelines)
    end
end

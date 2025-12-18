classdef PropellerModel < AnalysisModule
    % PropellerPolars determines the propeller polars, which are required
    % for further analysis. 
    
    % Nick van den Dungen (2016)

    properties
        PropellerPolars
        PropellerMap
    end    
    
    methods
        function    obj = PropellerModel(controllerHandle)
                    obj = obj@AnalysisModule(controllerHandle);
        end
    end
    
    methods (Static)
        [PropEfficiency] = getPropEfficiency(obj, Airspeed, Thrust, Altitude)
        [Re] = getRe(Altitude,Airspeed,Chord);
        [J] = getAdvanceRatio(FanDiameter, RPM, Airspeed);
        [PolarsDataInterpolated] = InterpolatePolarsData(obj,PropellerPolars,propeller, Altitude, Airspeed);
    end
    
end
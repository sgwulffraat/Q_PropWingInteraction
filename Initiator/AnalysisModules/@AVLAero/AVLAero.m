classdef AVLAero < AnalysisModule

    methods
        function self = AVLAero(controllerHandle)
            self = self@AnalysisModule(controllerHandle);
        end
        
        polar = getTrimmedPolar(self, mach, alphas, deltaCm)
        
        result = getTotals(self, mach, alpha, elevator)
        result = getSurfaceResults(self, mach, alpha, elevator)
        stripForces = getStripForces(self, mach, alpha, elevator)
        result = getStabilityDerivatives(self, mach, alpha, elevator)
    end
    
    methods (Access = private)
        results = runAVL(self, geometry, cases)
    end
    
    methods (Static, Access = private)
        result = getParameterInStruct(resultStruct, path)
        result = getColumnsFromDataSets(resultStruct, path, columnName)
    end
    
    properties (Access = private)
        CaseResults
        
        CaseData
        PolarData
        Totals
        SurfaceForces
        StripForces
        StabilityDerivatives
        BodyAxisDerivatives
    end
    
end
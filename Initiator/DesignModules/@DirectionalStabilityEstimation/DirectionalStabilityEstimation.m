classdef DirectionalStabilityEstimation < DesignModule
%DIRECTIONALSTABILITYESTIMATION Implements the DirectionalStabilityEstimation module
    
    methods
        function obj = DirectionalStabilityEstimation(controllerHandle)
                obj = obj@DesignModule(controllerHandle);
        end
    end
        
    methods (Access = private)
        [Tail]                  = VToptimization(obj) 
        [Mass,equivalentMass]   = VTobjective(obj,x,Inputs)
        [c,ceq]                 = VTnonlincon(obj,x,Inputs)
        [Tail,Inputs]           = VTconvert(obj,X,Inputs,I2O)
        CLmax                   = airfoilCLmax(obj,AFdata,Rc,M)
        DorsalFin               = VTdorsal(obj,Tail);
        sharpness               = getAirfoilSharpness(obj,Shared)
        [KVHah0]                = endPlateHT(obj,Sh,Sv,zh,bv)
        
        renewDigitisedFigures(obj) 
        
    end
    
    methods (Static)
        Tail   = VTplanform(X,Inputs)
    end

end
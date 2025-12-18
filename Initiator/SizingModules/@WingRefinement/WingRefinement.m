classdef WingRefinement < SizingModule
%WINGREFINEMENT Improved design of the main wing
    
    methods
        function obj = WingRefinement(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
        end
        
        % Main functions
        refineTwist(obj,CL);
        refineRoot(obj,CL);
        
        % Wing root design functions
        [newRootAirfoil] = wingRootDesign(obj,Wing,CL)
        
        % External
        AVL = runAVL(obj,Wing,CL,Mach)
        [XfoilData,incidence] = runXfoil(obj,Airfoil,Cl,Mach)
        
        % Optimization objective function
        [totalError] = CpOptimFun(obj,CST,wing,Constants)
        
        % Root effect functions
        [diffCp] = diffCpThickness(obj,iterAirfoil,SweepQC)
        [diffCpLift] = diffCpLift(obj,Constants)
        
        % Plot and writing to file
        handle = plotResults(obj,Start,Final,Incidence,Constants,wing,equivalentWing)
        writeAirfoil(obj,refinedRootAirfoil,airfoilFile)
        
        % helper functions
        %[xRef,yRef,zRef] = getReferenceDimensions(obj)
    end
end

% Original: M.B. Sol, 2015
% Revised: J.Y. Boersma, 2016
classdef DesignConvergence < WorkflowModule
    %DESIGNCONVERGENCE Runs ClassI, ClassII and ClassII.V until converged
    
    properties
        IterationData = struct;
        
        % Initial state of convergence, will be updated when it finishes
        Class1Trigger = true;
        WingThrustInput = struct();
        Class1HybridInput = struct();
        GeometryInput = struct();
        Class2Input = struct();
        
        % Only starting tolerance, will be refined in the convergence
        tolerances = [1 1 1]*0.01;
    end

    methods
        function obj = DesignConvergence(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
        end
        
        % MTOM convergence
        convergeWeights(obj)
        convergeWeightsHybrid(obj)
        
        % Plotting of MTOM convergence
        FigureHandle = plotConvergence(obj,iteration,MAlog,C25log,FigureHandle,MTOMs,FFs,Errors,LDmaxHist)
        
        % Writing temporary output for comparison
        WriteCompOutput(obj)
    end
    
end


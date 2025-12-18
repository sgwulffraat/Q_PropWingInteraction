classdef ParasiteDragEstimation < AnalysisModule
    
    properties (Constant)
        Data = ParasiteDragEstimation.getData;
    end

    properties
        Part % Name of part running in Xfoil
    end
    
    methods
        function obj = ParasiteDragEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
        
        [CDf,Swet] = wingDrag(obj,theWing,Transition,CL)
        [CDf,Swet] = horizontalTailDrag(obj,theTail,Transition,CL)
        [CD0,CDb,CDl,Swet] = fuselageDrag(obj,theFuselage,Transition,CL)
        [CD0,Swet] = engineDrag(obj,theEngine,Transition)
        [Transition] = getTransitionPoint(obj,CL,Airfoil,Re,Mach,Sweep,Ncrit,Trip,runAlpha)
    end
    
    methods (Static)
        [CDf,Swet] = verticalTailDrag(obj,Tail,Transition,CL)
        Data = getData;
    end
end
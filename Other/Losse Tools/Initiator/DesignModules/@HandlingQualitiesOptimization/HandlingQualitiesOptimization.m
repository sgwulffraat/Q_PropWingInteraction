classdef HandlingQualitiesOptimization < DesignModule
    
     methods
        function obj = HandlingQualitiesOptimization(controllerHandle)
            obj = obj@DesignModule(controllerHandle);
        end
     end
     
     methods (Access = public)
         [Aero] = AeroParam(obj,Aero,AircraftData,HT)
         [StickFixedNPSM,StickFixedNP,ControlStall,ControlTakeoffRotation,CGminX,CGmaxX] = CGLimits(obj,Aero,AircraftData,HT,LQR,CCD)
         [c_uneq, c_eq] = NonLinConstraints(x,obj,Aero,AircraftData,LQR,CCD)
         [Derivatives,Aero] = DerivativesEstimation(obj,Aero,AircraftData,HT)
         [CDf,CDi] = DragCalc(obj,HT,Aero,AircraftData)
         [HT] = HTplanform(X,obj,LQR,CCD)
         [Weight] = HTWeight(obj,HT,Fuselage,AircraftData)
         [CDi,CL_ht] = InducedDrag(Aero,Lh,CGlocation,obj,MAC,HT,AircraftData)
         [J] = objective(x,obj,Aero,AircraftData,CDf0,CDi0,HTWeight0,LQR,CCD)
         [RouthSP, Psp,omega_sp] = RouthAlgorithm(obj,LTI,Ac,Aero,Derivatives,LQR,CCD,AircraftData)
         [Ac, K] = SASdesign(obj,LTI,x,LQR,CCD)
         [LTI] = FindDynamics(obj,Derivatives,AircraftData,Aero)
         [Aero] = StabilityAero(obj,WingApex,Aero,AircraftData,TailAspectRatio)
         [AircraftData,Aero] = DataCollect(obj)
         [CDf] = ParasiticDrag(obj,HT,ReTransition,Tail,Aero,Data)
   
         
     
     end
     methods (Static)
         Data = getData
     end
   properties
       Aero
       AircraftData
       Tail
       Wing
       Data
   end
   
    
end

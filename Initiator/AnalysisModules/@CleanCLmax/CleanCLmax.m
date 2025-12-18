classdef CleanCLmax < AnalysisModule
    %CLMAX
    
      properties
        Data;
      end   
    
    methods
        function obj = CleanCLmax(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
 
            
        end
    end
    
     methods
        [Input] = CLmaxInput(obj)
        [Cla] = AirfoilLiftCurveSlope(obj,AFdata,Rc,M)
        [CLmax_wf] = FuselageCorrection(obj,Input,CLmax_w)
        [MatrixA] = InfluenceMatrix(obj,AFdata)
        [MatrixFlap] = InfluenceMatrixFlap(obj,AFmain,AFflap)
        


     end
     
  
    
    methods (Access = protected)
     [Clmax,Cla,AFcamber] = airfoilCLmax(obj,AFdata,Rc,M)   
     [Clmax_dist,YClmax,Cla_mainsections,Zcamber] = Clmax_spanwise(obj,Input) 
     [Yle_wing,Spanloading,CL] = AVLClean(obj,Input,CLa,AOA)
     [Yle_wing,Spanloading,CL] = AVLHighLift(obj,Input,CLa,AOA,FlapGeom,Claf_HighLift)
     [CPdiff,a_eff,CD_eff] = ConstantVortex(obj,AFdata,Alpha,Mach,InfluenceMatrix)
     [CriticalDifference] = CritCPdiff(obj,Re,Mach)
     [CLmaxTO,AstallTO] = CleanCLmaxTailOff(obj,Input)
     [CLmaxTO,AstallTO] = HighLiftCLmaxTailOff(obj,Input,FlapGeom)
 
    end
    
end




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
        writeInput(obj,Input,fileName,CLa)
        writeAirfoils(obj,Input)
        [Input] = CLmaxInput(obj)
        [CLa] = WingLiftCurveSlope(obj,Input,Cla)
        [Cla] = AirfoilLiftCurveSlope(obj,Airfoil,Rc,M)
        [AOA] = getAlpha(obj,Input,CL_AOA,CLa)
        [CLmax_wf] = FuselageCorrection(obj,Input,CLmax_w)
     end
     
  
    
    methods (Access = protected)
     [Clmax,Cla] = airfoilCLmax(obj,Airfoil,Rc,M)   
     [Clmax_dist,YClmax,Cla_mainsections] = Clmax_spanwise(obj,Input) 
     [Yle_wing,Spanloading,CL] = AVLspanloading(obj,Input,CLa,AOA)  
    end
    
end


classdef TornadoVLM < AnalysisModule
    %TORNADOVLM handles a Tornado VLM routine, supplemented with several empirical corrections and post-processing for several quasi-conventional aircraft configurations.
    
    properties
        Aero = struct;
    end
    
    methods
        function obj = TornadoVLM(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
        
        function reset(obj)
            obj.Aero = struct;
            reset@AnalysisModule(obj);
        end
        
    end
    
    methods (Access = private)
        geo = torn_geo(obj)
        calc_aero(obj,aero,geo)
        calc_aero_empirical(obj,part,Run,M,aero,CG)
        settings = getGridSettings(obj)
        [foils] = tornadoFoils(obj,WingObj)
    end
    
    methods (Static)
        [results,ref,lattice] = run_Tornado(geo,wake,Alt,Mach,alpha,beta,P,Q,R,CC,ref_point)
        state = torn_State(Alt,M,CC,alpha,beta,P,Q,R)
        
    end
    
end


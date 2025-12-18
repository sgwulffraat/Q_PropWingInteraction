classdef AVLVLM < AnalysisModule
    %AVLVLM Use of AVL to estimate aerodynamics

    properties
        Data;
    end    
    
    methods
        function obj = AVLVLM(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
    
    methods
        [Input,airfoilList,controlList] = createInput(obj,AVLDir)
        writeInput(obj,Input,AVLDir,fileName)
        writeAirfoil(obj,airfoil)
        results = runAVL(varargin)
        results = runAVLPrandtlTrim(varargin)
        [Input,airfoilList,controlList] = AVLtestBWB(obj,Wings,Fuselages,NcWing,NsWing)
    end
    
    methods (Access = protected)        
        [CL, alpha, Cm_des] = trim(obj, CL, CL_des, Cm_des, alpha, CL_alpha, Cm_alpha, delta_u, Lmat, B)
        [u] = fxpMethod(obj, B, m_des, CAA, e, J_error)
        [delta_u] = dcMethod(obj, B, m, u, CAA, saturation)
        [u] = daMethod(obj, B, m_des, CAA)
        
    end

end
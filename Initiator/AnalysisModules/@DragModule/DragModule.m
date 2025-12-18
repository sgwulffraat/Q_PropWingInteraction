classdef DragModule < AnalysisModule
    %DragPolar
    
    methods
        function obj = DragModule(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
            obj.DefaultModuleInput.Detail = 'FixedCG';
            obj.DefaultModuleInput.minCL = -0.2;        % Starting CL of the polars
            obj.DefaultModuleInput.PolarPoints = 50;    % Number of points in a polar
        end
    end
    
    properties
        CDclean % Clean polar
        eCruise
        CDtakeoff % partially flapped polar
        eTakeOff
        CDlanding % full flapped/slatted polar
        eLanding
        CDcleanCG % Clean polar at several CG locations
        CL % CL vector for all polars
        CG % CG vector for CG polar
        
        CDmin % Minimum CD
        CLmin % CL at minimum CD
        
        LDmax % Maximum Lift-over-drag ratio
        CL_LDmax % CL at LDmax
        CD_LDmax % CD at LDmax
    end
    
    methods
        function CD = DragPolarClean(obj,CL,CG)
            if exist('CG','var')
                % Assuming CG shift is only defined by change in X
                CD = interp2(obj.CL,obj.CG,obj.CDcleanCG,CL,CG,'spline');
            else
                CD = interp1(obj.CL,obj.CDclean,CL,'spline');
            end
        end
        
        function CD = DragPolarTakeoff(obj,CL)
            CD = interp1(obj.CL,obj.CDtakeoff,CL,'spline');
        end
        
        function CD = DragPolarLanding(obj,CL)
            CD = interp1(obj.CL,obj.CDlanding,CL,'spline');
        end
        
        CDind = getDFSInducedDrag(obj, CLh)

    end
    
end
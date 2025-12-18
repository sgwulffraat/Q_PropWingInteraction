classdef DFDC < AnalysisModule
    %DFDC Use of DFDC to estimate ducted fan performance
    % Nick van den Dungen (2016)

    properties
        Input; % This field should be used to input the DFDC input parameters
    end    
    
    methods
        function obj = DFDC(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
    end
    
    methods
        results = runDFDC(varargin);
        plotDFDCgeometry(obj,DFDCgeometry);

    end

end
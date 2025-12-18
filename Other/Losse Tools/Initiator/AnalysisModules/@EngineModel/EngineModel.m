classdef EngineModel < AnalysisModule
    %ENGINEMODEL Estimates engine performance
    
    methods
        function    obj = EngineModel(controllerHandle)
                    obj = obj@AnalysisModule(controllerHandle);
        end
    end
	
	properties
		MIME_model;
	end
    
end


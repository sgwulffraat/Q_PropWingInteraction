classdef XMLWriter < WorkflowModule
    %XMLWRITER Writes data to the XML file
    
    properties
    end
    
    methods
        function obj = XMLWriter(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
        end
    end
    
    methods (Access = protected)
        writePartData(obj,h);
    end
    
    methods (Static)
        fromStruct(h,xpath,structure,overwrite)
    end
    
    methods (Static, Access = protected)
        partData = createPartData(ThePart)
    end
    
end


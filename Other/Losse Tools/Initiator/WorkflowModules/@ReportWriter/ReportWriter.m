classdef ReportWriter < WorkflowModule
    %REPORTWRITER Writes a LaTeX report
    
    properties
        FileName
    end
    
    properties (Access = private)
        FileHandle
    end
    
    methods
        function obj = ReportWriter(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
        end
    end
    
    methods (Access = protected)
        makeEPS(obj,moduleName)
        writeFigure(obj,figureFile,caption,width)
        writeTable(obj,table,title)
    end
    
end


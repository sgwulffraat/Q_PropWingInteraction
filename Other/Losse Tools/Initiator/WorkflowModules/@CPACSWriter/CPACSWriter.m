classdef CPACSWriter < WorkflowModule
    %CPACSWRITER Writes a CPACS file
    
    properties (Access = private)
        InternalData = struct;
    end
    
    methods
        function obj = CPACSWriter(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
        end
    end
    
    methods (Access = private)
        [partXPath,partName,partUID] = writePartHeader(obj,part,modelXpath)
        uid = getUID(obj,partName)
        writePlacement(obj,h,xpath,name,varargin)
    end
    
    methods (Static)
        writeXYZVector(h,xpath,name,x,y,z)
        writePointList(h,xpath,name,x,y,z)
    end
    
end


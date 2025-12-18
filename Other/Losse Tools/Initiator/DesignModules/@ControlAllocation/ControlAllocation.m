classdef ControlAllocation < DesignModule
%CONTROLALLOCATION Allocates the controls to parts
    
    methods
        function obj = ControlAllocation(controllerHandle)
            obj = obj@DesignModule(controllerHandle);
            
            obj.DefaultModuleInput.FusElevatorHinge = 0.8;
            obj.DefaultModuleInput.FusElevatorSpan = 1.0;
        end
    end
    methods (Access = protected)
        addSectionsBWStartEnd(~, minNrElevBW, BW_W, endSpanElev, startSpanElev)
        addSectionsMWStartEnd(~, minNrElevMW, MW, endSpanElev, startSpanElev)
        placeElevators(obj)
    end
   
end


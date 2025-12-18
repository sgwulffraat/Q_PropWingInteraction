classdef ForceMoment < aswe.BoundaryCondition
    
    properties
        XForce
        YForce
        ZForce
        XMoment
        YMoment
        ZMoment
    end
    
    properties (Constant, Access = protected)
        Types = {'Force', 'Moment'}
    end
    
    methods
        function self = ForceMoment(varargin)
            self = self@aswe.BoundaryCondition(varargin{:});
        end
    end
    
    methods (Static)
        function props = getAllDof()
            props = aswe.BoundaryCondition.getAllDof(aswe.ForceMoment.Types);
        end
    end
end

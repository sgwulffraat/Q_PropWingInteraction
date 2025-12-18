classdef Element1D < I3.SimpleBase & matlab.mixin.Heterogeneous
    %FEMELEMENT Superclass for all 1D elements
    
    properties
        Id
        Nodes
        ElasticModulus
        Area
    end
    
    properties (Constant, Abstract)
        DegreesOfFreedom
    end
    
    properties (Dependent)
        Length
        StiffnessMatrix
    end
    
    properties (Dependent, Access = protected)
        Points
    end
    
    methods
        function self = Element1D(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function pnts = get.Points(self)
            pnts = zeros(2,3);
            for idx = 1:2
                pnts(idx,:) = self.Nodes(idx).Location;
            end
        end
        
        function len = get.Length(self)
            len = norm(diff(self.Points));
            if I3.IsEqualTol(len, 0)
                Log.warning('Element %i has almost zero length',self.Id);
            end
        end
        
        function k = get.StiffnessMatrix(self)
            kLocal = self.getStiffnessMatrix;
            t = self.getDcmMatrix;
            k = t.' * kLocal * t;
        end
    end
    
    methods (Abstract)
        t = getDcmMatrix(self)
    end
    
    methods (Abstract, Access = protected)
        k = getStiffnessMatrix(self)
    end
    
    methods (Access = protected)
        function check(self)
            if length(self.Nodes) ~= 2
                error('Invalid id of nodes.');
            end
            greaterThanZero = @(val) val > 0;
            self.checkPropery({'Area', 'ElasticModulus'}, greaterThanZero);
        end
    end
end


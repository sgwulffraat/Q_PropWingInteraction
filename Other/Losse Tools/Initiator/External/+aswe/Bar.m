classdef Bar < aswe.Element1D
    
    properties (Constant)
        DegreesOfFreedom = {'u','v','w'};
    end
    
    methods
        function self = Bar(varargin)
            self = self@aswe.Element1D(varargin{:});
        end
    end
    
    methods (Access = protected)
        function k = getStiffnessMatrix(self)
            k = [1 -1;-1 1] * (self.Area * self.ElasticModulus)/self.Length;
        end
        
        function t = getDcmMatrix(self)
            vAxial = diff(self.Points);
            lambda = Vector2dcm(vAxial);
            t = blkdiag(lambda(1,:),lambda(1,:));
        end
    end
    
end

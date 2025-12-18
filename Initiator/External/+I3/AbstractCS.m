classdef AbstractCS < I3.SimpleBase
    %ABSTRACTCS Base class for all coordinate systems
    
    properties (Access = private)
        Reference
    end
    
    properties (Constant, Access = protected)
        ReferencePlane = [0 0 0 1 0 0 0 1 0];
        ReferenceBasisTransform = eye(4);
    end
    
    properties (Abstract, Dependent)
        BasisTransform
        Location
    end
    
    properties (Dependent)
        Transform
        DCMatrix
    end

    methods
        function self = AbstractCS(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function transform = get.Transform(self)
            transform = self.getTransform;
        end
        
        function dcm = get.DCMatrix(self)
            transform = self.getTransform;
            dcm = transform(1:3,1:3);
        end
    end
    
    methods (Access = private)
        function transform = getTransform(self)
            transform = self.BasisTransform;
            if ~isempty(self.Reference)
                transform = transform * self.Reference.Transform;
            end
        end
    end
end

classdef CoordinateSystem < I3.Base & I3.AbstractCS
    %COORDINATESYSTEM Coordinate system class
    
    properties (Access = public)
        Reference
    end
    
    properties (Dependent, SetObservable)
        Location
        BasisTransform
    end
    
    properties (Access = private)
        mBasisTransform
    end
    
    methods
        function self = CoordinateSystem(varargin)
            self = self@I3.Base(varargin{:});
            if isempty(self.Reference)
                self.Reference = I3.GlobalCS;
            end
        end
        
        function location = get.Location(self)
            location = self.BasisTransform(1:3,4)';
        end
        
        function set.Location(self, loc)
            self.BasisTransform(1:3,4) = loc';
        end
        
        function t = get.BasisTransform(self)
            if isempty(self.mBasisTransform)
                self.mBasisTransform = self.ReferenceBasisTransform;
            end
            t = self.mBasisTransform;
        end
        
        function set.BasisTransform(self, t)
            self.mBasisTransform = t;
        end
    end
    
    methods (Static)
        cs = fromVectors(location, firstVector, secondVector, varargin)
        cs = fromNormal(location, normal, varargin)
        cs = fromEulerAngles(location, angles, sequence, varargin)
    end
end

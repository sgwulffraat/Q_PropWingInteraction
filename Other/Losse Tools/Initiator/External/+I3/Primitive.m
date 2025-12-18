classdef Primitive < I3.Base
    
    properties (SetObservable)
        CoordinateSystem = I3.GlobalCS
    end
    
    properties (Dependent)
        Positioned
    end
    
    properties (Access = private)
        mPositioned
    end
    
    methods
        function self = Primitive(varargin)
            self = self@I3.Base(varargin{:});
        end
        
        function primitive = get.Positioned(self)
            if isempty(self.mPositioned)
                self.mPositioned = self.copy;
                self.mPositioned.position;
                self.mPositioned.CoordinateSystem = I3.GlobalCS;
            end
            primitive = self.mPositioned;
        end
    end
    
    methods (Abstract, Access = protected)
        draw(self, ax, varargin)
    end
    
    methods (Access = protected)
        function position(self)
            self.CoordinateSystem = I3.GlobalCS;
        end
        
        function invalidate(self)
            invalidate@Base(self);
            self.mPositioned = [];
        end
    end
    
    methods (Static)
        function transform = createScalingTransform(scalingFactor,referencePoint)
            if length(scalingFactor) == 1
                transform = createScaling3d(referencePoint,scalingFactor);
            elseif length(scalingFactor) == 3
                transform = createScaling3d(referencePoint,...
                    scalingFactor(1),scalingFactor(2),scalingFactor(3));
            else
                Log.error('Invalid scaling factors.');
            end
        end
    end
end

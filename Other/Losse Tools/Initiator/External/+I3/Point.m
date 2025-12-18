classdef Point < I3.Primitive
    
    properties (SetObservable)
        Location
    end
    
    properties (Dependent)
        Count
    end
    
    methods
        function self = Point(varargin)
            self = self@I3.Primitive(varargin{:});
        end
        
        function n = get.Count(self)
            n = size(self.Location,1);
        end

        function points = scale(self, scalingFactor, referencePoint)
            if nargin == 2
                referencePoint = [0 0 0];
            end
            transform = Primitive.createScalingTransform(scalingFactor,referencePoint);
            newPnts = transformPoint3d(self.Location, transform);
            points = Point('Location', newPnts);
        end
    end
    
    methods (Access = protected)
        function position(self)
            self.Location = transformPoint3d(self.Location, self.CoordinateSystem.Transform);
            position@I3.Primitive(self);
        end
        
        function draw(self, ax, varargin)
            options.Color = Initiator.Settings.geometry.plots.pointColor;
            options = ProcessArguments(options,varargin{:});
            
            locs = self.Positioned.Location;
            scatter3(ax, locs(:,1), locs(:,2), locs(:,3),...
                'Marker','+','MarkerEdgeColor',options.Color,...
                'LineWidth',1);
        end
    end
end

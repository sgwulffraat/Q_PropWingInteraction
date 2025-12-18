classdef Loft < Geometry
    %LOFT Lofted geometry between sections in X,Y,Z space
    
    properties (SetObservable, GetObservable)
        Sections % Array of Section objects (Airfoils)
        Closed = true; % If set to true, first and last element are connected
    end
    
    methods
        function obj = Loft(controllerHandle)
            obj = obj@Geometry(controllerHandle);
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


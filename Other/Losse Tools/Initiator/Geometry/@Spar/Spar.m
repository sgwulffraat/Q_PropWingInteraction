classdef Spar < Part
    %SPAR Spar object
    
    properties (SetObservable, GetObservable)
        ChordFractions
        Symmetric
        Mirror
    end
    
    properties (Access = private)
        ContainingSections
    end
    
    methods
        % Extend creation method to include handles to sections
        function obj = Spar(name,controllerHandle,ContainingSections)
            obj = obj@Part(name,controllerHandle);
            obj.ContainingSections = ContainingSections;
            obj.uGridSize = 1;
            obj.vGridSize = 1;
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


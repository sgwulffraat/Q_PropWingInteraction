classdef Battery < Part
%SQUARE Simple square
 
    properties (SetObservable, GetObservable)
        Type
        Length  % Length in [m]
        Width   % Width in [m]
        Height
    end
 
    methods
        function obj = Battery(name,controllerHandle)
            % Call superclass instantiation method
            obj = obj@Part(name,controllerHandle);
        end
    end
 
    methods (Access = protected)
        generate(obj)
    end
 
end
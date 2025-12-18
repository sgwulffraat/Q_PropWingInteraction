classdef ULD < Part
    %ULD Unit load device for the Cargo
    
    properties (SetObservable, GetObservable)
        Height0
        Height1
        Width0
        Width1
        SecondChamfer
        Depth
        MassFull
        MassEmpty
        Volume
        Mirror
    end
    
    properties (Access = private)
        Face
    end
    
    methods
        function obj = ULD(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
        
        % Add closing face to getGeometry method
        function [X,Y,Z,Face] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
            Face = obj.Face;
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


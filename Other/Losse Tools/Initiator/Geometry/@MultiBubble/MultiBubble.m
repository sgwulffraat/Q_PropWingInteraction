classdef MultiBubble < Part
    %MULTIBUBBLE
    
    properties (SetObservable, GetObservable)
        Type = 'MultiBubble'
        
        Length
        Width
        Height
        
        InPart
    end
    
    methods
        function obj = MultiBubble(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end


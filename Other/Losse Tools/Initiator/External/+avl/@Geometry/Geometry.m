classdef Geometry < avl.Input
    
    properties (GetObservable, SetObservable)
        Header avl.Header
        Surfaces avl.Surface
        Bodies avl.Body
    end
    
    methods
        function self = Geometry(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        [names, controlsDict] = getControls(self)        
        str = getString(self)
        writeToFile(self, fileName)
    end
    
    methods (Static)
        geometry = readFromFile(fileName)
        el = nextLine(varargin)
    end
end

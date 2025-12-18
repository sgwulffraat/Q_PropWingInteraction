classdef (Sealed) GlobalCS < I3.AbstractCS & I3.SingletonBase
    %GLOBALCS The global coordinate system
    
    properties (SetAccess = private)
        Reference
    end
    
    properties (Dependent)
        Location
        BasisTransform
    end
    
    methods
        function csObj = GlobalCS(varargin)            
            % We only want to allow a single instance of this class.
            % make sure this doesn't happen recursively
            persistent isCalled
            if isempty(isCalled) || ~isCalled
                isCalled = true; %#ok<NASGU>
                csObj = I3.SingletonBase.getInstance('I3.GlobalCS');
                isCalled = false;
            end
        end
        
        function t = get.BasisTransform(self)
            t = self.ReferenceBasisTransform;
        end
        
        function location = get.Location(self)
            location = self.BasisTransform(1:3,4)';
        end
    end
    
end

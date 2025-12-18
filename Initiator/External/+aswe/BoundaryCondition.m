classdef BoundaryCondition < I3.SimpleBase & matlab.mixin.Heterogeneous
    
    properties
        OnNode
        CoordinateSystem  = I3.GlobalCS
    end
    
    properties (Constant, Access = protected)
        Directions = {'X', 'Y', 'Z'}
    end
    
    methods
        function self = BoundaryCondition(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function values = getAllValues(self)
            props = self.getAllDof;
            nDof = length(props);
            nLoads = cellfun(@(p) self.(p), props,'UniformOutput',false);
            maxSize = max(cellfun(@(val) numel(val), nLoads));
            values = nan(maxSize,nDof);
            for idx = 1:nDof
                if ~isempty(self.(props{idx}))
                    values(:,idx) = self.(props{idx});
                end
            end
        end
    end
    
    methods (Static)
        function props = getAllDof(types)
            props = cellfun(@(t) strcat(aswe.BoundaryCondition.Directions, t),...
                types, 'UniformOutput', false);
            props = [props{:}];
        end
    end
    
end

classdef Load < I3.SimpleBase & matlab.mixin.Heterogeneous
    %LOAD Load superclass
    properties
        Surface (1,1) aswe.WingSurface
    end
    
    methods
        function self = Load(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
    end
    
    methods (Abstract)
        loads = calculateNodalLoads(self, nodes)
    end
    
    methods (Static, Access = protected)
        function locs = getNodeLocations(nodes)
            locs = vertcat(nodes.Location);
        end
        
        function loads = createLoads(nodes, forces, moments)
            dofLabels = aswe.ForceMoment.getAllDof;
            values = [forces moments];
            nDof = size(values,2);
            removeColumn = false(1,nDof);
            for idx = 1:nDof
                if all(values(:,idx) == 0)
                    removeColumn(idx) = true;
                end
            end
            args = [dofLabels;num2cell(values,1)];
            args = args(:,~removeColumn);
            loads = aswe.ForceMoment('OnNode',nodes,args{:});
        end
    end
end

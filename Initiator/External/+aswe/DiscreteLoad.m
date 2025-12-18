classdef DiscreteLoad < aswe.Load
    %DISCRETELOAD Discrete load
    properties
        Eta (1,1) double
        Location (1,3) double
        Forces (1,3) double
        Moments (1,3) double
    end

    methods
        function self = DiscreteLoad(varargin)
            self = self@aswe.Load(varargin{:});
        end
        
        function load = calculateNodalLoads(self, nodes)
            nodeLocations = aswe.Load.getNodeLocations(nodes);
            nodeSpans = [0;cumsum(sqrt(sum(diff(nodeLocations).^2,2)))];
            nodeEtas = nodeSpans/nodeSpans(end);
            
            % find nearest node
            nodeIdx = find(nodeEtas <= self.Eta, 1, 'last');
            attachmentLocation = interp1(nodeEtas,nodeLocations,self.Eta);
            
            momentArm = self.Location - attachmentLocation;
            inducedMoments = cross(self.Forces,momentArm);
            
            dofLabels = aswe.ForceMoment.getAllDof;
            args = [dofLabels;num2cell([self.Forces self.Moments+inducedMoments])];
            load = aswe.ForceMoment('OnNode',nodes(nodeIdx),args{:});
        end
    end
end

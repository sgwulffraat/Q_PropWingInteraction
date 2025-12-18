classdef InertialLoad < aswe.Load
    %INERTIALLOAD Inertial load, used for structure weight and fuel weight
    properties
        LoadFactor (1,3) double
    end
    
    properties (Dependent, Access = protected)
        Eta (1,:) double
        Masses (1,:) double
    end
    
    properties (Access = private)
        mEta
        mMasses
    end

    methods
        function self = InertialLoad(varargin)
            self = self@aswe.Load(varargin{:});
        end
        
        function eta = get.Eta(self)
            if isempty(self.mEta)
                [self.mEta, self.mMasses] = self.getEtaMasses;
            end
            eta = self.mEta;
        end
        
        function mass = get.Masses(self)
            if isempty(self.mMasses)
                [self.mEta, self.mMasses] = self.getEtaMasses;
            end
            mass = self.mMasses;
        end
        
        function loads = calculateNodalLoads(self, nodes)
            etas = self.Eta(:);
            etaForces = self.Masses(:) .* self.LoadFactor * 9.80665;
            
            nodeLocations = aswe.Load.getNodeLocations(nodes);
            nodeSpanLoc = [0;cumsum(sqrt(sum(diff(nodeLocations).^2,2)))];
            nodeEtas = nodeSpanLoc/nodeSpanLoc(end);
            nodeSpans = [0;diff(nodeEtas)]/2+[diff(nodeEtas);0]/2;
            etaSpans = [0;diff(etas)]/2+[diff(etas);0]/2;
            specificForces = etaForces ./ etaSpans;

            forces = interp1(etas,specificForces,nodeEtas) .* nodeSpans;
            forces(isnan(forces)) = 0;
            moments = zeros(length(nodes),3);
            
            loads = aswe.Load.createLoads(nodes, forces, moments);
        end
    end
    
    methods (Access = protected, Abstract)
        [eta,masses] = getEtaMasses(self);
    end
end

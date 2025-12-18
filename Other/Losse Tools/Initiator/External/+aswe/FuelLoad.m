classdef FuelLoad < aswe.InertialLoad
    %FUELLOAD Description of the class

    properties
        FuelMass
    end
    
    methods
        function self = FuelLoad(varargin)
            self = self@aswe.InertialLoad(varargin{:});
        end
    end
    
    methods (Access = protected)
        function [eta, masses] = getEtaMasses(self)
            nodeLocations = [];
            sectionAreas = [];
            for idx = 1:length(self.Surface.Trunks)
                newLocs = self.Surface.Trunks(idx).NodeLocations;
                newAreas = [self.Surface.Trunks(idx).BeamSections.SectionArea]';
                if idx > 1
                    newLocs = newLocs(2:end,:);
                end
                nodeLocations = [nodeLocations; newLocs];
                sectionAreas = [sectionAreas; newAreas];
            end
            
            beamPositions = cumsum([0;sqrt(sum(diff(nodeLocations).^2,2))]);
            nodeEtas = beamPositions/beamPositions(end);
            beamLengths = diff(beamPositions);
            dEta = diff(nodeEtas);
            eta = nodeEtas(1:end-1) + dEta/2;
            beamVolumes = sectionAreas.*beamLengths;
            keepEta = eta > self.Surface.FuelTankStartEta & eta < self.Surface.FuelTankStopEta;
            eta = eta(keepEta);
            beamVolumes = beamVolumes(keepEta);
            masses = (self.FuelMass/sum(beamVolumes)) * beamVolumes;
        end
    end
end

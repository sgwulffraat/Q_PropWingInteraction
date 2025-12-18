classdef StructureLoad < aswe.InertialLoad
    %STRUCTURELOAD Description of the class

    methods
        function self = StructureLoad(varargin)
            self = self@aswe.InertialLoad(varargin{:});
        end
    end
    
    methods (Access = protected)
        function [eta, masses] = getEtaMasses(self)
            nodeLocations = [];
            specificMasses = [];
            for idx = 1:length(self.Surface.Trunks)
                newLocs = self.Surface.Trunks(idx).NodeLocations;
                newMasses = [self.Surface.Trunks(idx).BeamSections.SpecificMass]';
                if idx > 1
                    newLocs = newLocs(2:end,:);
                end
                nodeLocations = [nodeLocations; newLocs];
                specificMasses = [specificMasses;newMasses];
            end
            beamPositions = cumsum([0;sqrt(sum(diff(nodeLocations).^2,2))]);
            nodeEtas = beamPositions/beamPositions(end);
            beamLengths = diff(beamPositions);
            dEta = diff(nodeEtas);
            eta = nodeEtas(1:end-1) + dEta/2;
            masses = specificMasses.*beamLengths;
        end
    end
end

classdef WingStructure < I3.SimpleBase
    %WINGSTRUCTURE Description of the class
    
    properties
        Surfaces aswe.WingSurface
        LoadCases struct
        
        BeamElasticModulus
        BeamShearModulus
        
        EnableStructureLoads = true
    end
    
    properties (Dependent)
        Sections
        Trunks
        NodeLocations
        NodesEta
        SectionNodeNumbers
        
        Nodes
        Beams
        FemModels
        
        Stresses
        Mass
    end
    
    properties (Access = private)
        mNodes
        mBeams
        mFemModels
        mStresses
    end
    
    methods
        function self = WingStructure(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function trunks = get.Trunks(self)
            trunks = aswe.WingTrunk.empty;
            nTrunks = 0;
            for idx = 1:length(self.Surfaces)
                sTrunks = length(self.Surfaces(idx).Trunks);
                trunks(nTrunks+1:nTrunks+sTrunks) = self.Surfaces(idx).Trunks;
                nTrunks = nTrunks + sTrunks;
            end
        end
        
        function locations = get.NodeLocations(self)
            nBeams = sum([self.Trunks.BeamCount]);
            locations = nan(nBeams+1,3);
            
            nextLocIdx = 1;
            for idx = 1:length(self.Trunks)
                trunkNodeLocs = self.Trunks(idx).NodeLocations;
                if idx > 1
                    trunkNodeLocs = trunkNodeLocs(2:end,:);
                end
                nLocs = size(trunkNodeLocs,1);
                locations(nextLocIdx:nextLocIdx+nLocs-1,:) = trunkNodeLocs;
                nextLocIdx = nextLocIdx+nLocs;
            end
            
            if any(isnan(locations))
                error('Invalid node locations.');
            end
        end
        
        function eta = get.NodesEta(self)
            distances = cumsum([0 sqrt(sum(diff(self.NodeLocations).^2,2))]);
            eta = distances/distances(end);
        end
        
        function sections = get.Sections(self)
            sections = aswe.WingSection.empty;
            for idx = 1:length(self.Trunks)
                if idx == 1
                    sections(1:2) = self.Trunks(1).Sections;
                else
                    if self.Trunks(idx-1).Sections(2) ~= self.Trunks(idx).Sections(1)
                        warning('Connecting trunks to not share the same section.');
                    end
                    sections(idx+1) = self.Trunks(idx).Sections(2);
                end
            end
        end
        
        function sectionNodeNumbers = get.SectionNodeNumbers(self)
            beamCounts = [self.Trunks.BeamCount];
            sectionNodeNumbers = cumsum([1 beamCounts]);
        end
        
        function nodes = get.Nodes(self)
            if isempty(self.mNodes)
                self.mNodes = self.createNodes;
            end
            nodes = self.mNodes;
        end
        
        function beams = get.Beams(self)
            if isempty(self.mBeams)
                self.mBeams = self.createBeams;
            end
            beams = self.mBeams;
        end
        
        function model = get.FemModels(self)
            if isempty(self.mFemModels)
                self.mFemModels = self.createFemModel;
            end
            model = self.mFemModels;
        end
        
        function stresses = get.Stresses(self)
            if isempty(self.mStresses)
            	self.mStresses = self.calculateStresses;
            end
            stresses = self.mStresses;
        end
        
        function mass = get.Mass(self)
            mass = sum([self.Trunks.Mass]);
        end
    end
    
    methods (Access = private)
        function nodes = getSurfaceNodes(self, surface)
            nodes = aswe.Node.empty;
            cIndex = 0;
            for idx = 1:length(self.Surfaces)
                nSections = length(self.Surfaces(idx).Sections);
                nodeIdices = self.SectionNodeNumbers(cIndex+1:cIndex+nSections);
                cIndex = cIndex+nSections-1;
                if surface == self.Surfaces(idx)
                    nodes = self.Nodes(nodeIdices(1):nodeIdices(end));
                end
            end
        end
        
        nodes = createNodes(self)
        beams = createBeams(self)
        loads = createLoads(self, caseIndex)
        bcs = getBoundaryConditions(self)
        model = createFemModel(self)
        stresses = calculateStresses(self)
    end
end

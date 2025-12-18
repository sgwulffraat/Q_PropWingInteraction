classdef FemModel < I3.SimpleBase
    %MODEL FEM Model class
    properties
        Elements
        BoundaryConditions
    end
    
    properties (Dependent)
        Nodes
        NodeIndices
        DegreesOfFreedom
        StiffnessMatrix
        Results
    end
    
    properties (Access = private)
        IsPrepared = false
        
        mStiffnessMatrix
        mIndices
        
        mResults
        
        mNodes
        mNodeIndices
        
        mNodeCounter = 0;
        mElementCounter = 0;
    end
    
    methods
        function self = FemModel(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function nodes = get.NodeIndices(self)
            if isempty(self.mNodeIndices)
                [self.mNodes, self.mNodeIndices] = self.getNodes;
            end
            nodes = self.mNodeIndices;
        end
        
        function nodes = get.Nodes(self)
            if isempty(self.mNodes)
                [self.mNodes, self.mNodeIndices] = self.getNodes;
            end
            nodes = self.mNodes;
        end
        
        function labels = get.DegreesOfFreedom(self)
            % list of the used degrees of freedom
            [~, idx] = max(arrayfun(@(el) length(el.DegreesOfFreedom), self.Elements));
            labels = self.Elements(idx).DegreesOfFreedom;
        end
        
        function k = get.StiffnessMatrix(self)
            if isempty(self.mStiffnessMatrix)
                self.mStiffnessMatrix = self.calculateStiffnessMatrix;
            end
            k = self.mStiffnessMatrix;
        end
        
        function res = get.Results(self)
            if isempty(self.mResults)
                self.mResults = self.getResults;
            end
            res = self.mResults;
        end

        function idx = nextNode(self)
            idx = self.mNodeCounter + 1;
            self.mNodeCounter = idx;
        end
        
        function idx = nextElement(self)
            idx = self.mElementCounter + 1;
            self.mElementCounter = idx;
        end
        
        function reset(self)
            self.mStiffnessMatrix = [];
            self.mIndices = [];
            self.mNodes = [];
            self.mNodeIndices = [];
            self.IsPrepared = false;
        end
        
        plot(self, varargin)
    end
    
    methods (Access = private)
        [nodes, nodeIdxs] = getNodes(self)
        prepare(self)
        k = calculateStiffnessMatrix(self)
        [kMat, rhsVec] = applyBoundaryConditions(self)
        [loads, deformations] = solve(self)
        results = getResults(self)
        plotModel(self, axisHandle, options)
        plotDeformations(self, axisHandle, options)
    end
end

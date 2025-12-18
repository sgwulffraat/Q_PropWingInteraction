classdef Session < I3.Base
    
    properties
        Geometry avl.Geometry
        Cases avl.RunCase
        ModelName char = 'model'
    end
    
    properties (Dependent)
        Results
        
        ExecutablePath
        TempDir
    end
    
    properties (Access = private)
        mExecutableOverride
        mTempDir
        mCwd
        
        mModelFile
        mCaseFile
        mRunFile
        
        mResults
    end
    
    methods
        function self = Session(varargin)
            self = self@I3.Base(varargin{:});
            self.mCwd = pwd;
        end
        
        function path = get.ExecutablePath(self)
            if isempty(self.mExecutableOverride)
                if ispc
                    path = fullfile(self.mCwd, 'External', 'AVL', 'avl.exe');
                else
                    path = 'avl'; % Assuming AVL is on $PATH
                end
            else
                path = self.mExecutableOverride;
            end
        end
        
        function set.ExecutablePath(self, path)
            self.mExecutableOverride = path;
        end
        
        function path = get.TempDir(self)
            if isempty(self.mTempDir)
                self.mTempDir = tempname;
                mkdir(self.mTempDir);
            end
            path = self.mTempDir;
        end
        
        function results = get.Results(self)
            if isempty(self.mResults)
                self.runAvl;
                for i = 1:length(self.Cases)
                    if i == 1
                        results = self.getCaseResult(self.Cases(i).Number);
                    else
                        results(i) = self.getCaseResult(self.Cases(i).Number);
                    end
                end
                self.mResults = results;
            end
            results = self.mResults;
        end
        
        function reset(self)
            self.mResults = [];
            if ~isempty(self.mTempDir)
                rmdir(self.mTempDir, 's');
            end
            self.mTempDir = [];
        end
        
        function delete(self)
            if ~isempty(self.mTempDir)
                rmdir(self.mTempDir, 's');
            end
        end
        
    end
    
    methods (Access = private)
        runAvl(self)
        generateCaseFile(self, fileName)
        generateRunFile(self, fileName)
        collectAirfoilFiles(self, target)
        
        result = getCaseResult(self, caseNumber)
        
        result = readTotalForces(self, dataString)
        result = readStripForces(self, dataString)
        result = readSurfaceForces(self, dataString)
        result = readBodyDerivatives(self, dataString)
        result = readStabilityDerivatives(self, dataString)
        result = readHingeMoments(self, dataString)
    end
    
    methods (Static)
        varStruct = getAllVars(dataString, delimiter)
        varStruct = replaceControlNames(varStruct, controlsDict)
        outStr = validFieldname(str)
    end
end

function result = getCaseResult(self, caseNumber)

result = struct;
result.Number = caseNumber;

allFiles = dir(fullfile(self.TempDir, sprintf('case-%i.*', caseNumber)));
for i = 1:length(allFiles)
    [~, ~, ext] = fileparts(allFiles(i).name);
    filePath = fullfile(allFiles(i).folder, allFiles(i).name);
    
    content = fileread(filePath);
    switch ext
        case '.ft'
            result.Totals = self.readTotalForces(content);
        case '.fs'
            result.StripForces = self.readStripForces(content);
        case '.fn'
            result.SurfaceForces = self.readSurfaceForces(content);
        case '.sb'
            result.BodyAxisDerivatives = self.readBodyDerivatives(content);
        case '.st'
            result.StabilityDerivatives = self.readStabilityDerivatives(content);
        case '.hm'
            result.HingeMoments = self.readHingeMoments(content);
        otherwise
            warning('File %s not read into results.', allFiles(i).name);
    end
end
end
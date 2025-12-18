function generateRunFile(self, fileName)

    function writeResult(n, label)
        fprintf(fileId, '%s\ncase-%i.%s\n', label, n, label);
    end

runFile = fullfile(self.TempDir, fileName);
fileId = fopen(runFile, 'w');
fprintf(fileId, 'load %s\n', self.mModelFile);
fprintf(fileId, 'case %s\n', self.mCaseFile);
fprintf(fileId, 'oper\n');

for i = 1:length(self.Cases)
    n = self.Cases(i).Number;
    fprintf(fileId, '%i\nx\n', n);
    writeResult(n, 'st');
    writeResult(n, 'sb');
    writeResult(n, 'ft');
    writeResult(n, 'fn');
    writeResult(n, 'fs');
    % writeResult(i, 'fe');
    % writeResult(i, 'fb');
    % writeResult(n, 'hm');
    % writeResult(i, 'vm');
end
fprintf(fileId, '\nquit\n');
fclose(fileId);
self.mRunFile = runFile;
end
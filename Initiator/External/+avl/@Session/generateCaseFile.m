function generateCaseFile(self, fileName)
caseFile = fullfile(self.TempDir, fileName);
fileId = fopen(caseFile, 'w');
cleanFile = onCleanup(@() fclose(fileId));
self.mCaseFile = fileName;

for i = 1:length(self.Cases)
    if isempty(self.Cases(i).Number)
        self.Cases(i).Number = i;
    end
    header = sprintf('%s\n Run case %2i:  %s\n\n',...
        repmat('-',1,45), self.Cases(i).Number, self.Cases(i).Name);
    fprintf(fileId, '%s%s\n', header, self.Cases(i).getString);
end
end
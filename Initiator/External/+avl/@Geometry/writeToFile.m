function writeToFile(self, fileName)
fileId = fopen(fileName, 'w');
fileClean = onCleanup(@() fclose(fileId));
fprintf(fileId, '%s', self.getString);
fprintf(fileId, '\n#Generated on: %s by %s\n', ...
    datetime('now'), java.lang.System.getProperty('user.name'));
end
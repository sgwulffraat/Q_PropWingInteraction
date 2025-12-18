function runAvl(self)
self.mModelFile = [self.ModelName '.avl'];
modelFile = fullfile(self.TempDir, self.mModelFile);
self.Geometry.writeToFile(modelFile);

caseFile = [self.ModelName '.case'];
runFile = [self.ModelName '.run'];

self.generateCaseFile(caseFile);
self.generateRunFile(runFile);
self.collectAirfoilFiles(self.TempDir);

sourceDir = cd(self.TempDir);
goBack = onCleanup(@() cd(sourceDir));

if ispc
    jsystem(['"' self.ExecutablePath '" < ' runFile ' > NUL']);
else
    setenv('GFORTRAN_STDIN_UNIT', '5');
    setenv('GFORTRAN_STDOUT_UNIT', '6');
    setenv('GFORTRAN_STDERR_UNIT', '0');
    [~,~] = jsystem(['"' self.ExecutablePath '" < ' runFile ' > /dev/null']);
    setenv('GFORTRAN_STDIN_UNIT', '-1');
    setenv('GFORTRAN_STDOUT_UNIT', '-1');
    setenv('GFORTRAN_STDERR_UNIT', '-1');
end
end
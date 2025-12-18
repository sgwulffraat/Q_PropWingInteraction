function result = readBodyDerivatives(self, dataString)

[~, controlsDict] = self.Geometry.getControls;

derivString = regexp(dataString, '(?<=Geometry-axis derivatives...).*', 'match', 'once');
fileResults = avl.Session.getAllVars(derivString);
result = avl.Session.replaceControlNames(fileResults, controlsDict);

end
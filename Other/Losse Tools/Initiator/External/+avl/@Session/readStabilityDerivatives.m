function result = readStabilityDerivatives(self, dataString)

[~, controlsDict] = self.Geometry.getControls;

% handle last lines differently
derivString = regexp(dataString, '(?<=Stability-axis derivatives...).*(?=Neutral point)', 'match', 'once');
lastLines = regexp(dataString, '(?<=Neutral point).*', 'match', 'once');

fileResults = avl.Session.getAllVars(derivString);
result = avl.Session.replaceControlNames(fileResults, controlsDict);

lastResults = avl.Session.getAllVars(lastLines);
result.Xnp = lastResults.Xnp;

end
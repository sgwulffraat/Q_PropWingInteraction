function FindAll

results = searchAllFiles('getSetting\(',pwd);
writeToFile(results,'Setting','settings.csv');

results = searchAllFiles('getModuleResults\(',pwd);
writeToFile(results,'Module','results.csv');

results = searchAllFiles('getModuleHandle\(',pwd);
writeToFile(results,'Module','handles.csv');

results = searchAllFiles('findPart\(',pwd);
writeToFile(results,'Part','parts.csv');

results = searchAllFiles(' obj\.Aircraft\.Requirements\.',pwd);
writeToFile(results,'Requirement','requirements.csv');

results = searchAllFiles('obj\.Aircraft\.MissionRequirements\.',pwd);
writeToFile(results,'Requirement','missionRequirements.csv');

results = searchAllFiles(' obj\.Aircraft\.ConfigurationParameters\.',pwd);
writeToFile(results,'Parameter','configurationParameters.csv');

results = searchAllFiles(' obj\.Aircraft\.PerformanceParameters\.',pwd);
writeToFile(results,'Parameter','performanceParameters.csv');

results = searchAllFiles(' obj\.ModuleInput\.',pwd);
writeToFile(results,'InputParameter','moduleInput.csv');

results = searchAllFiles(' obj\.Results\.',pwd);
writeToFile(results,'Result','moduleResults.csv');

disp('Written results to .csv files');

end
classdef HLDAnalysis < AnalysisModule
% Module performs a very simple analysis of effects of high-lift devices on wing lift (to be included in horizontal stability estimation; lift curve/ pitching moment)
% No sizing is performed, all high-lift devices are analysed and return
% Results contains the least complex that fits on the wing; others are stored for reference
% NB Torenbeek wing weight in Class 2 already accounts for the presence of HLD'simple

% Both LE and TE devices are computed
  
    methods
        function self = HLDAnalysis(controllerHandle)
            self = self@AnalysisModule(controllerHandle);
        end
    end
	
	methods (Static, Access = private)
		selection = simplestHLD(alldevices,Swf_Smax)
		allTEdevices = analyzeTE(inputs,ModuleAssumptions, Wing)
		allLEdevices = analyzeLE(inputs,ModuleAssumptions, Wing)
    end
end
In here I have tried to include all files that I have added or modified in the initiator in order to include the aero-propulsive and aero-structural models. (I can't promise its complete)

The 3 modules were added to the AnalysisModules 

The following files are changed in order to include the AP model deltas for the cruise phase:
	-ConvergeWeightsHybrid.mat is modified and found in WorkflowModules\@DesignConvergence
	-MissionAnalysisCruise.mat is modfied and is found in External/HybridClass1
	-MissionAnalysisClass1Hybrid.mat is modified and found in SizingModules\@Class1Hybrid

modulesHybrid.xml is found in settings and was changed to include the new AP and FEM models and dependencies.

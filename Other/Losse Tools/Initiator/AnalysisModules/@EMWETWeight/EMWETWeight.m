classdef EMWETWeight < AnalysisModule
    %EMWET EMWET Wing weight estimation
    
    methods
        function obj = EMWETWeight(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
            obj.DefaultModuleInput.UpperPanelMaterial = obj.Controller.getSetting('EMWETUpperPanelMaterial');
            obj.DefaultModuleInput.LowerPanelMaterial = obj.Controller.getSetting('EMWETLowerPanelMaterial');
            obj.DefaultModuleInput.FrontSparMaterial = obj.Controller.getSetting('EMWETFrontSparMaterial');
            obj.DefaultModuleInput.RearSparMaterial = obj.Controller.getSetting('EMWETRearSparMaterial');
            obj.DefaultModuleInput.nMax = obj.Controller.getSetting('MaxLoadFactor');
            obj.DefaultModuleInput.safetyFactor = obj.Controller.getSetting('SafetyFactor');
            obj.DefaultModuleInput.StiffenedPanelEfficiencyFactor = obj.Controller.getSetting('EMWETStiffenedPanelEfficiencyFactor');
            obj.DefaultModuleInput.RibPitch = obj.Controller.getSetting('EMWETRibPitch');
        end
    end
    
    methods (Static)
        output = runEMWET(in)
    end
    
end


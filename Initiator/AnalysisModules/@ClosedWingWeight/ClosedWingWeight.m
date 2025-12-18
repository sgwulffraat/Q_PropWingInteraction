classdef ClosedWingWeight < AnalysisModule
    %Closed wing weight estimation
    
    methods
        function obj = ClosedWingWeight(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
            obj.DefaultModuleInput.WingBoxMaterial = obj.Controller.getSetting('WingBoxMaterial');
            obj.DefaultModuleInput.nMax = obj.Controller.getSetting('MaxLoadFactor');
            obj.DefaultModuleInput.RibPitch = obj.Controller.getSetting('RibPitch');
            obj.DefaultModuleInput.BeamElements = obj.Controller.getSetting('BeamElements');
            obj.DefaultModuleInput.Trim = obj.Controller.getSetting('WingWeightTrim');
            obj.DefaultModuleInput.FoS = obj.Controller.getSetting('SafetyFactor');
            obj.DefaultModuleInput.Torenbeek = obj.Controller.getSetting('UseTorenbeek');
            obj.DefaultModuleInput.elevPositBWFW = obj.Controller.getSetting('elevPositBWFW');
            obj.DefaultModuleInput.elevPositBWRW = obj.Controller.getSetting('elevPositBWRW');    
            obj.DefaultModuleInput.elevGainBWFW = obj.Controller.getSetting('elevGainBWFW');
            obj.DefaultModuleInput.elevGainBWRW = obj.Controller.getSetting('elevGainBWRW'); 
        end
    end
    
    methods (Static)
        output = runClosedWingWeight(id)
        id = createInput(obj,in);
        writeAirfoil(Dir,airfoil,id);
    end
    
end


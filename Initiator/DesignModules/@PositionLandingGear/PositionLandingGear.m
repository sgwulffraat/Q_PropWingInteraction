classdef PositionLandingGear < DesignModule
    %POSITIONLANDINGGEAR Summary of this class goes here
    %   Detailed explanation goes here
    
    methods
        function obj = PositionLandingGear(controllerHandle)
            obj = obj@DesignModule(controllerHandle);
            obj.DefaultModuleInput.NumStruts = obj.Controller.getSetting('NumStruts');
            obj.DefaultModuleInput.MinSelectedAirportFlex = obj.Controller.getSetting('MinSelectedAirportFlex');
            obj.DefaultModuleInput.MinSelectedAirportRigid = obj.Controller.getSetting('MinSelectedAirportRigid');
            obj.DefaultModuleInput.HeatsinkMaterial = obj.Controller.getSetting('HeatsinkMaterial');
            obj.DefaultModuleInput.MainGearStowage = obj.Controller.getSetting('MainGearStowage');
            obj.DefaultModuleInput.MainGearStowageWidth = obj.Controller.getSetting('MainGearStowageWidth');
            obj.DefaultModuleInput.FuselageFairingHeight = obj.Controller.getSetting('FuselageFairingHeight');
            obj.DefaultModuleInput.NoseGearStowage = obj.Controller.getSetting('NoseGearStowage');
            obj.DefaultModuleInput.MinNoseGearLoad = obj.Controller.getSetting('MinNoseGearLoad');
            obj.DefaultModuleInput.MaxNoseGearLoad = obj.Controller.getSetting('MaxNoseGearLoad');
            obj.DefaultModuleInput.TyreLoadSF = obj.Controller.getSetting('TyreLoadSF');
%             obj.DefaultModuleInput.GabrielConcept = obj.Controller.getSetting('GabrielConcept');
%             obj.DefaultModuleInput.xCGaft = [];
%             obj.DefaultModuleInput.xCGfwd = [];
        end
    end
    
    methods (Access = protected)
      findLowestLandingGear(obj,WeightResults)
      [MainGearPart,NoseGearPart] = designBogies(obj,WeightResults)
      getLandingGearWeight(obj)
      
      makeGearPlots(obj,MainGearPart,NoseGearPart)
    end
    
    properties (Access = protected)
        xRef
        zRef
        debug
        displayWarnings
        
        h_g
        F_n_CGfwd
        F_m_CGaft
        MainGearPosition
        MainGearLength
        NoseGearPosition
        NoseGearLength
        NoseGearNWheels
        NoseBogieSStrutCylCxx
        NoseBogieSStrutSparCxx
        NoseBogieDStrutSparCxx
        SparX
        SparY
        SparZ
    end
end
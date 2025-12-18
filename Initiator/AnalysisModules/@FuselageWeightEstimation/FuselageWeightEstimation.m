classdef FuselageWeightEstimation < AnalysisModule
    %FUSELAGEWEIGHTESTIMATION The fuselage weight estimation is a class 2.5
    %weight estimation method for that is able to estimate the fuselage
    %weight of oval fuselages. The method is also capable of estimating the
    %weight of conventional circular fuselages.
    
    properties (SetAccess = private, GetAccess = public)
        % Input
        SkinMaterial
        FrameMaterial
        FacingMaterial
        CoreMaterial
        CargoFloorMaterial
        
        % Intermediate results
        Loads
        Loadcases
        LoadcaseDefs
        WettedArea
        
        % Additional structural sizing information
        AdditionalResults
        
        AnalyzeIndividualPanels
        
        Sections
    end
    
    properties (SetAccess = private, GetAccess = private)
        Thickness
        AircraftWeightData
        AircraftAeroData
    end
    
    methods
        function obj = FuselageWeightEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
            
            % Only used in this module
            s.SkinMaterial          = obj.Controller.getSetting('FWESkinMaterial');
            s.FrameMaterial         = obj.Controller.getSetting('FWEFrameMaterial');
            s.FacingMaterial        = obj.Controller.getSetting('FWEFacingMaterial');
            s.CoreMaterial          = obj.Controller.getSetting('FWECoreMaterial');
            s.CargoFloorMaterial    = obj.Controller.getSetting('FWECargoFloorMaterial');
            s.MinimumGageThickness  = obj.Controller.getSetting('FWEMinimumGageThickness');
            s.PaxTransverseLoad     = obj.Controller.getSetting('FWEPaxTransverseLoad');
            s.CargoTransverseLoad   = obj.Controller.getSetting('FWECargoTransverseLoad');
            s.BurstPressureSafetyFactor = obj.Controller.getSetting('FWEBurstPressureSafetyFactor');
            s.UseCabinAltitude      = obj.Controller.getSetting('FWEUseCabinAltitude');
            s.MinimumCabinAltitude  = obj.Controller.getSetting('FWEMinimumCabinAltitude');
            s.MaximumCabinDifferentialPressure = obj.Controller.getSetting('FWEMaximumCabinDifferentialPressure');
            s.MinimumCabinDifferentialPressure = obj.Controller.getSetting('FWEMinimumCabinDifferentialPressure');
            s.CabinAltitude         = obj.Controller.getSetting('FWEMinimumCabinAltitude');
            s.LandingLoadFactor     = obj.Controller.getSetting('FWELandingLoadFactor');
            s.LandingGearLoadFraction=obj.Controller.getSetting('FWELandingGearLoadFraction');
            s.NumberOfBarrels       = obj.Controller.getSetting('FWENumberOfBarrels');
            s.StiffenerType         = obj.Controller.getSetting('FWEStiffenerType');
            s.MinimumFuelFraction   = obj.Controller.getSetting('FWEMinimumFuelFraction');
            s.TrapezoidalEffectiveLength= obj.Controller.getSetting('FWETrapezoidalEffectiveLength');
            
            % Also used in other modules
            s.MaxLoadFactor         = obj.Controller.getSetting('MaxLoadFactor');
            s.MinLoadFactor         = obj.Controller.getSetting('MinLoadFactor');
            s.SafetyFactor          = obj.Controller.getSetting('SafetyFactor');
            s.FuselageFrameSpacing  = obj.Controller.getSetting('FuselageFrameSpacing');
            
            obj.DefaultModuleInput = s;
        end
        
        Loadcases = getLoadcases(obj, LoadsMembers, Thickness)
        obj = generateLoadCases( obj )
        Thickness = firstThicknessEstimate( obj )
        obj = getLongitudinalLoads(obj)   
        [LoadsMembers, Thickness] = getLongitudinalLoadsMembers( obj, Thickness )
        obj = getLateralLoads(obj)
        obj = getTranverseLoads(obj)
        obj = getPressureLoads(obj)
        [ MassDistributionData, massCGres ] = CreateMassDistribution(obj, WeightData, weightHandle, FuselagePart, AllParts, AllShortNames)
        [ Results, Thickness ] = getMass( obj, Thickness, Loadcases)
        [ Results, Thickness ] = getMassComposite( obj, Thickness, Loadcases )
        Thickness = sizeSections(obj, Thickness, Loadcases)
        Thickness = sizeTrapezoid(obj, Loadcases, Thickness)
        Thickness = sizeSkin(obj, Thickness, Loadcases)
        [frame] = sizeFrames(obj);
        [frame, frameWeights, frameXoptim] = sizeFramesElasticCenter(obj, Loadcases, Thickness)
        [ ] = PlotResults( obj )
    end
    
    methods (Static)
        [tf,tc,W,Ef] = sizeBeam(tf, tc, FacingMaterial,CoreMaterial,CaseLong,CaseLat,CaseShearflow,Length,TransverseLoad,Cycles,EffectiveLengthMultiplier,frameSpacing,paneltype, IsFloor)
        [total] = sumMassesCG(partStruct,ignoreList);
        v = AvgValues(arr)
        [ SideForceData ] = CreateLateralDistribution(obj, AllParts, WeightData, SpeedTakeOff, ClimbpropEff)
        [ AeroDistributionData ] = CreateAeroDistribution( AeroData, AllParts, AllShortNames )
        [totalMass,totalCG] = sumStruct(partStruct,ignoreList)
        X = SparsX(CurrentPart)
        [ c, ceq ] = FailureForMetalSkin( tsk,tst,p,w,PanelLength,material,MaxCaseLong,MaxCaseHoop,MaxCaseShear,Radius, NOF, x0 )
        [ minw, pitch, smeared_thickness, stiffener_E, skin_E, skin_t, TotSkinWeight, TotStringWeight ] = GenerateStiffenedPanel( loads, a, b, networks )
    end
end
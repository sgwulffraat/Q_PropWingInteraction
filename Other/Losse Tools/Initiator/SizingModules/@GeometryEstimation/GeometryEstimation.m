classdef GeometryEstimation < SizingModule
%GEOMETRYESTIMATION Estimates the dimensions and placement of the aircraft parts
    
    methods
        function obj = GeometryEstimation(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
            
            obj.DefaultModuleInput.DefaultAirfoil   = obj.Controller.getSetting('DefaultAirfoil');
            
            obj.DefaultModuleInput.MainWingXPosition = obj.Controller.getSetting('MainWingXPosition');
            obj.DefaultModuleInput.SparPositions    = obj.Controller.getSetting('SparPositions');
            obj.DefaultModuleInput.WingFuelTankSpanPosition = obj.Controller.getSetting('WingFuelTankSpanPosition');
            obj.DefaultModuleInput.MainWingKinkLocation = obj.Controller.getSetting('MainWingKinkLocation');
            
            obj.DefaultModuleInput.HTVolumeCoeff    = obj.Controller.getSetting('HorizontalTailVolumeCoefficient');
            obj.DefaultModuleInput.HTAspectRatio    = obj.Controller.getSetting('HorizontalTailAspectRatio');
            obj.DefaultModuleInput.HTTaper          = obj.Controller.getSetting('HorizontalTailTaper');
            obj.DefaultModuleInput.HTailFuelTankSpanPosition = obj.Controller.getSetting('HTailFuelTankSpanPosition');
            obj.DefaultModuleInput.HT_TcRatio       = 0.1;
            
            obj.DefaultModuleInput.VTVolumeCoeff    = obj.Controller.getSetting('VerticalTailVolumeCoefficient');
            obj.DefaultModuleInput.VTTAspectRatio   = obj.Controller.getSetting('VerticalTTailAspectRatio');
            obj.DefaultModuleInput.VTTTaper         = obj.Controller.getSetting('VerticalTTailTaper');
            obj.DefaultModuleInput.VTAspectRatio    = obj.Controller.getSetting('VerticalTailAspectRatio');
            obj.DefaultModuleInput.VTTaper          = obj.Controller.getSetting('VerticalTailTaper');
            obj.DefaultModuleInput.VTailAngle       = obj.Controller.getSetting('VTailAngle');
            obj.DefaultModuleInput.VTailFuelTankSpanPosition = obj.Controller.getSetting('VTailFuelTankSpanPosition');
            obj.DefaultModuleInput.VT_TcRatio       = 0.12;
            
            obj.DefaultModuleInput.CVolumeCoeff     = obj.Controller.getSetting('CanardVolumeCoefficient');
            obj.DefaultModuleInput.CAspectRatio     = obj.Controller.getSetting('CanardAspectRatio');
            obj.DefaultModuleInput.CTaper           = obj.Controller.getSetting('CanardTaper');
            obj.DefaultModuleInput.CanardAngle      = obj.Controller.getSetting('CanardAngle');
            
            obj.DefaultModuleInput.CanardCanardXPosition = obj.Controller.getSetting('CanardCanardXPosition');
            obj.DefaultModuleInput.TSACanardXPosition = obj.Controller.getSetting('TSACanardXPosition');
            
            obj.DefaultModuleInput.DorsalFinRootLengthFraction = obj.Controller.getSetting('DorsalFinRootLengthFraction');
            obj.DefaultModuleInput.DorsalFinLESweep 	= obj.Controller.getSetting('DorsalFinLESweep');
        end
        
        % estimation methods
        estimateControlSurfaces(obj);
        estimateDuctedFanSystem(obj);
        estimateDuctedFanSytemManual(obj);
        estimateDuctedFanSytemNewton(obj);
        estimateDuctedFanSystemInterpolate(obj);
        estimateDuctedFanSystemSimple(obj);
        estimateDuctedFanSytemAR(obj);
        estimateEngines(obj);
        estimateFuselage(obj);
        estimateWing(obj);
        estimateBoxWing(obj);
        estimatePylons(obj);
        FuelGeometric = estimateFuelVolume(obj);
        MainWings = estimateBlendedWing(obj,span,rootChord,sweepsLE,tipChord,sections);
        [Alpha,CL,CD,CM] = RunXfoil(obj,Airfoil,alpha)
        [CLcRatio,ys,zs] = getLiftDistribution(obj,MTOM)
        
        % placement methods (non-static)
        positionControlSurfaces(obj);
        positionEngines(obj);
        positionFuselage(obj);
        positionWing(obj);
        
        % helper functions
        [xRef,yRef,zRef,posRef] = getReferenceDimensions(obj)
        [equivalentHorizontal] = equivalentDUUCHTail(obj);
    end
    
    properties (Access = private)
        WeightResults % Slot used in DesignConvergence loop
        ReferenceArea
    end
    
    methods (Static)
        % placement methods (static)
        [total] = sumMassesCG(partStruct,ignoreList);
        positionVerticalTail(obj);
        positionHorizontalTail(obj);
        positionDorsalFin(obj);
        [HTeffData] = getHTailEffectiveness(obj, FlightMode, WingApex);
        [PylonCleanArea] = getPylonCleanArea(obj);
        [HTailArm, VTailArm, PylonArm] = getTailArm(obj,WingApex);
        estimateDuctedFanSystemFast(obj, HTailEffectiveness, WingApex);
    end
    
    methods (Access = private)
        [sections,sectionPositions,twists,tcRatios] = getSections(obj,hasKink)
        [wingDihedral] = getDihedral(obj)
        [wingTaper] = getTaper(obj,wingSweepQC)
        [wingSweepLE,wingSweepQC] = getSweep(obj,cruiseMach,CLcruise,avgTC,halfSpan,wingArea)
        [tapers,sweepsLE,dihedrals,rootChord,tipChord] = makeSectional(obj,wingTaper,wingSweepLE,wingDihedral,span,referenceArea,kinkSpanLocation)
    end
end


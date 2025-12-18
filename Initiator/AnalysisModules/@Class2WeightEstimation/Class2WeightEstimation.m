classdef Class2WeightEstimation < AnalysisModule
    %CLASS2WEIGHTESTIMATION
    
    methods
        function obj = Class2WeightEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
            obj.CargoScalingFactor = 1;
            obj.DefaultModuleInput.UseClass25 = false;

        end
        
        [partResult, MassBreakdown] = getBWBairframeWeight(obj,part,methodResult)
        [results] = calculateReserveFuel(obj,missionSpec,missionFuel,missionStruct)
        [CGground,CGfly,EndCGHarm,MissionCG,CGFuelFit,HarmonicCargoData, PayloadCG] =  getAircraftCG(obj,OEM,OEM_CG,nr,title)
        handle = plot(obj);
    end
    
    methods (Access = protected)
        [results] = getMainWingWeight(obj,Part,Method)
        [results] = getWingWeight(obj,Part,Method)
        [results] = getFuselageWeight(obj,Part,Method)
        [results] = getEngineWeight(obj,Part,Method)
        [results] = getPaxWeight(obj)
        [results] = getCargoWeight(obj)
        [results] = getFurnishingWeight(obj,Method,OperationalItemsResults)
        [results] = getContainerWeight(obj)
        
        [results, wingGroup] = getSystemsWeight(obj)
        [results, wingGroup] = getLandingGearWeight(obj)
        [results, wingGroup] = getHybridElectricItems(obj)

        [MainGears,NoseGear] = getLandingGearPosition(obj,MainGears,NoseGear,Wing,Fuselage,Engines,Stowage,Nstruts,beta,theta,NoseGearLoad)
        [Layout,placement]   = getLandingGearLayout(obj,Nwheels);
        [results, wingGroup] = getFixedEquipmentWeight(obj,Method)
        [WingGroupRes, Class2Parts] = WeightDistribution(obj, Class2Parts)
        
        [results] = getOperationalItems(obj)
        
                
        [CGground,CGfly,h,EndCG,CGFuelFit, CGlimits] = getLoadingCGRange(obj,startM,startCG,Pax,Cargo,Fuel,SeatData,CargoData,FuelCG,CGHandle,PlotColour)
        
        createLandingGear(obj,MainGear,NoseGear,overwrite)
        
        missionEstimationClassII(obj,OEM)
        
        calculateTotals(obj)
        [Order, OrderY, OrderZ] = RowLogic(obj,ClassData,Arrangement)
        [RandomOrderedSeats] = RandomSeating(obj,SeatCoord,Arrangement,Pax)
        [ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = PlaceCargo(obj,CargoPosForem,CargoPosAft,CargoMass,MaxCargoPerCont,OEM_CG,NoBays)
        plotCGRange(obj,Masses,CGs,startM,startCG,paxM,cargoM,OpsBoundCGmin,OpsBoundCGmax)     
        
        E = rangeError(obj,W1,W2,weightResults,FFDescent,SFC,dragPolar,S,V,ATM)
    end
    
    methods (Static)
        [total] = sumStruct(partStruct,ignoreList);
        [Fuel,volume] = getFuel(obj)
%all old DUUC crap, not used (DO NOT use either!)
%         [PropMotorMass] = getPropMotorMass(obj,Method);
%         [PropMass] = getPropMass(obj,Method);
%         [DuctMass] = getDuctMass(obj,PropMass);
%         [CenterBodymass] = getPropCenterbodyMass(obj,Method);
%         [PylonResults] = getPylonMass(obj,PylonTipMass,MaxThrust)  
%         [PylonResults] = getPylonMassManual(obj,PylonTipMass,MaxThrust)
%         [PylonResults] = getPylonMassSimple(obj,PylonTipMass,MaxThrust)
    end
    
    properties 
        FuelScalingFactor
        PaxScalingFactor
        CargoScalingFactor
        MTOMMission
        MethodResults
        WingGroupResults
        CGFuelFit
        Loads
    end
    
    properties (Access = protected)
        WeightResults
        PerformanceData
        UsingClassI
        RemainingPayloadMass
        HasCargo
        EmpiricalCG
     end
    
end
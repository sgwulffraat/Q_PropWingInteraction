classdef HorizontalStabilityEstimation < DesignModule
    %Sizing and location of horizontal (stabilizing) surfaces
    
    methods
        function obj = HorizontalStabilityEstimation(controllerHandle)
            obj = obj@DesignModule(controllerHandle);
        end
        
        [Aero] = StabilityAero(obj,WingApex,Aero,AircraftData)
        [Aero] = DatcomPitchMoment(obj,Aero)
        [TailSize] = TailObjective(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,DrawXplot)
        [TailSize,newWingPosition] = TailAnalysis(obj,FwdWingApex,AftWingApex,Aero,AircraftData,DEHDA,DrawPlot)
        [Output] = TailObjectiveDUUC(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,Iteration)
        [results] = TailObjectiveDUUC2(obj,WingApex,Aero,AircraftData,DECDA,DEHDA,Iteration)
        [AircraftData, Aero] = InputVariables(obj)
        [DECDA,DEHDA] = FlowInterference(obj,AircraftData)
        %-% TOM
        [cases] = CreateFlightCases(obj,n)
        [DECDA,DEHDA,Flow] = FlowInterferenceProp(obj,AircraftData,in)
        output = DownWash(obj,incase)
        out = TailSlipstream(obj,incase,Engine)
        geom = SlipSection(obj,ref,incase)
        CLaeff = NACAFIG1098(obj,AR,Lambda)
        [caseout, Aero] = ProcessPropPower(obj,casein,Aero);
        [Cm25_wing_flaps,dCm25df] = FlapLiftMoment(obj,HLDresults,EqWing,Aero,AR,WingSweepQC,Condition,varargin)
        %-%
        [AircraftData] = LoadingDiagramDuctedFan(obj,AircraftData)
        UpdateHTailEffectiveness(obj, AircraftData, HTresults)
        [Planform, Intersections, HTresNew] = UpdateDFS(obj, AircraftData, HTresults, Aero)
        MU1 = TBFIGG15(obj,FlapType,CF_Cprime,DELTAF);
        MU2 = TBFIGG16(obj,BFB,TAPER);
        MU3 = TBFIGG17(obj,BFB,TAPER);
    end
    
    properties (Access = public)
        AircraftData
        Aero
        DEHDA
        DECDA
        WeightResults
    end
        
end
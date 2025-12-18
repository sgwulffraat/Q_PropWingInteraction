function convergeWeightsHybrid(obj)

% Initialize reference values and plots
Parameters.LD(1) = obj.Aircraft.PerformanceParameters.LDmax;
if isfield(obj.Aircraft.PerformanceParameters,'SFC')
    Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.SFC;
elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
    Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.BSFC;
end

FigureHandle = obj.plotConvergence(0);

% setting results struct for first run
Class1Input = struct();
Class1HybridInput = obj.Class1HybridInput;
GeometryInput = obj.GeometryInput;
Class2Input = obj.Class2Input;

% default triggers
Class2trigger = true;      % class 2 convergence only needs to run if the error is infeasible
AnalysisTrigger = true;    % analysis loop needs to always run since modules have not been run earlier
Class25Trigger = true;     % class 2.5 needs to always run since modules have not been run earlier

maxIters = obj.Controller.getSetting('DCmaxIterations');

% Tolerances [C2, MA, C25]
DCtolerances = obj.Controller.getSetting('DCtolerances');
% tolerances = [1 1 1]*0.01; % starting values
tolerances = DCtolerances;

% Loop counters
i=0;
j=0;
k=0;

runIteration = true;			
Errors.C2(1) = inf;
obj.Controller.runModule('Database');

while (Class25Trigger || Errors.C25(k) > tolerances(3) ) && runIteration %|| Errors.MA(j) > tolerances(2)
%     while (AnalysisTrigger || Errors.MA(j) > tolerances(2)) && runIteration
        while (Class2trigger || Errors.C2(i) > tolerances(1)) && runIteration
            % switch the class 2 trigger off
            Class2trigger = false;
            i = i+1;
            
            fprintf('\n=== Starting iteration %.0f ===\n',i);
            if i>maxIters
                fprintf('Design Convergence did not converge after %i iterations.\n', i-1);
%                 response = input('Do you want to continue 5 more iterations? [y/n]','s');
%                 if strcmpi(response,'y')
%                     maxIters = maxIters+5;
%                 else
                    runIteration = false;
                    break
%                 end
            end
            
            % Class 1 section (only runs until mission anlysis whereafter it must not adjust the FF)
            if obj.Class1Trigger
                obj.Controller.resetModule('Class1Hybrid');
                obj.Controller.removeModuleInput('Class1Hybrid');
                % write the previous weight results class 1 estimation input
                obj.Controller.writeModuleInput('Class1Hybrid',Class1HybridInput);
                if ~Class25Trigger
                    obj.Controller.removeModuleInput('Class2WeightEstimation');
                    obj.Controller.writeModuleInput('Class2WeightEstimation',Class2Input);
                end
            else   
                obj.Controller.removeModuleInput('Class2WeightEstimation');
                obj.Controller.writeModuleInput('Class2WeightEstimation',Class2Input);
                
            end
            
            %check all module inputs
            %check passing of weight data (OEM/MTOM)
            %check passing of fuel fraction 
            %check passing of aero data
            %check construction of drag polar
            %switch off plots class 1
            
            obj.Controller.writeModuleInput('Class1Hybrid',Class1HybridInput);
            obj.Controller.writeModuleInput('GeometryEstimation',GeometryInput);
            
            % reset modules (so completed = 0)
            obj.Controller.resetModule('FuselageConfigurator');
            obj.Controller.resetModule('GeometryEstimation');
            obj.Controller.resetModule('WingRefinement');
            obj.Controller.resetModule('ControlAllocation');
            obj.Controller.resetAllModules('AnalysisModules');
            obj.Controller.resetAllModules('DesignModules');           

            obj.Aircraft.PreliminarySizingCompleted = 0;
            
            obj.Controller.runModule('Class1Hybrid');
            
            % clear the class 2 results 
            Class2Results = struct;
            
            obj.Controller.removeModuleInput('DragModule');
            
            % run class2 - it will call everything from geometry estimation onwards for the updated MTOM
            obj.Controller.runModule('Class2WeightEstimation');

            obj.Controller.runModule('DragModule');
%             obj.Controller.runModule('EngineModel');
            
            if strcmpi(obj.Aircraft.Type,'BlendedWingBody') && Errors.C2(end)<0.02
                obj.Controller.runModule('BWBaero');
            end
            
            % results of class 2 weight using updated input MTOM and geometry
            Class2Results.WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
            DragPolarResults = obj.Controller.getModuleResults('DragModule');
            MTOMs.C2(i) = Class2Results.WeightResults.HarmonicMission.MTOM;
            FFs.C2(i)   = Class2Results.WeightResults.HarmonicMission.FFTotal;
                        
            if obj.Class1Trigger
                % store MTOM from previous run if class 1 was run
                Class1Results.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
                MTOMs.C1(i) = Class1Results.WeightResults.HarmonicMission.MTOM;
                FFs.C1(i) = Class1Results.WeightResults.HarmonicMission.FFTotal;               
                % Error C2 with C1
                Errors.C2(i) = abs(MTOMs.C2(i)-MTOMs.C1(i))/MTOMs.C1(i);
                Class1HybridInput = Class2Results;
            else
                MTOMs.C1(i) = NaN;
                FFs.C1(i) = NaN;
                if i>1
                    Errors.C2(i) = abs(MTOMs.C2(i)-MTOMs.C2(i-1))/MTOMs.C2(i-1);
                else
                    Errors.C2(i) = NaN;
                end
                % Inputs to modules requiring weight results                
                Class1HybridInput.WeightResults = Class2Results.WeightResults; 
                GeometryInput.WeightResults = Class2Results.WeightResults;
                Class2Input.WeightResults = Class2Results.WeightResults;
            end
            
            Class1HybridInput.DragMethod = 'Analytical';
            Class1HybridInput.CDmin = DragPolarResults.CDmin;
            Class1HybridInput.CLmin = DragPolarResults.CLmin;
            Class1HybridInput.SpanEfficiency = mean(DragPolarResults.eCruise);
            obj.Aircraft.PerformanceParameters.LDmax = DragPolarResults.LDmax;

            if ~obj.Class1Trigger && isfield(Class2Input,'MissionAnalysisFF')
                % Reset class 2 Ferry range calculation as mission anlysis has not run with the updated
                % geometric fuel volume
                Class2Input.MissionAnalysisFF = false;
            end
            
			Parameters.LD(i+1) = DragPolarResults.LDmax;
            if isfield(obj.Aircraft.PerformanceParameters,'SFC')
                Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.SFC;
            else
                Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.BSFC/1000;
            end                      
			   
            MAlog(i) = false;
            C25log(i) = false;
            obj.plotConvergence(i,MAlog,C25log,FigureHandle,MTOMs,FFs,Errors,Parameters);
            
            %%% end of the class 2 loop
			obj.Controller.showFigures
%             if Errors.C2(i) < tolerances(1)
%                 keyboard
%             end
        end

        
%         if ~runIteration
%             break
%         end				 
% 		%%% start of the analysis loop
%         % switch the analysis trigger off
%         AnalysisTrigger = false;
%         % mission alaysis will have run in this loop so Class 1 does not update FF
%         obj.Class1Trigger = false;
%         
%         MAlog(i) = true;
%         j = j+1;
%         
%         obj.Controller.runModule('MissionAnalysis');
%         %         obj.Controller.runModule('DirectionalStabilityEstimation')
%         
%         MissionResults = obj.Controller.getModuleResults('MissionAnalysis');
%         
%         % new MTOM based on updated fuel calculations from mission analysis
%         OEM = Class2Results.WeightResults.OEM;
%         PM = obj.Aircraft.Requirements.PayloadMass;
%         FM = MissionResults.Harmonic.FuelBurn.Total;
%         ZFM = OEM + PM;
%         MTOMs.MA(j) = OEM + PM + FM;
%         
%         % assign new fuel mass and fractions to missions and calculate TOM
%         Class2Results.WeightResults.HarmonicMission.FM = FM;
%         Class2Results.WeightResults.HarmonicMission.MTOM = MTOMs.MA(j);
%         Class2Results.WeightResults.HarmonicMission.FFMission = MissionResults.Harmonic.FuelFractions.Standard.Mission;
%         FFcorrection = Class2Results.WeightResults.HarmonicMission.FFTotal/MissionResults.Harmonic.FuelFractions.Total;
%         deltaFF = Class2Results.WeightResults.HarmonicMission.FFTotal-MissionResults.Harmonic.FuelFractions.Total;
%         rangeMissAnalysis = obj.Aircraft.Requirements.Range;
%         Class2Results.WeightResults.HarmonicMission.FFTotal = MissionResults.Harmonic.FuelFractions.Total;
%         if isfield(MissionResults.Harmonic.FuelBurn,'Extended')
%             Class2Results.WeightResults.HarmonicMission.FFReserve = MissionResults.Harmonic.FuelFractions.Extended.ReserveFuel;
%         end
%         
%         for n = 1:length(Class2Results.WeightResults.InputMissions)
%             Class2Results.WeightResults.InputMissions{n}.FM = MissionResults.InputMissions{n}.FuelBurn.Total;
%             PMinput = obj.Aircraft.MissionRequirements.Mission{n}.PayloadMass;
%             TOM = OEM + PMinput + MissionResults.InputMissions{n}.FuelBurn.Total;
%             ZFM = OEM + PMinput;
%             Class2Results.WeightResults.InputMissions{n}.TOM = TOM;
%             Class2Results.WeightResults.InputMissions{n}.FFMission = MissionResults.InputMissions{n}.FuelFractions.Standard.Mission;
%             Class2Results.WeightResults.InputMissions{n}.FFTotal =  MissionResults.InputMissions{n}.FuelFractions.Total;
%             if isfield(MissionResults.InputMissions{n}.FuelBurn,'Extended')
%                 Class2Results.WeightResults.InputMissions{n}.FFReserve = MissionResults.InputMissions{n}.FuelFractions.Extended.ReserveFuel;
%             end
%         end
%         
%         Class2Results.WeightResults.FerryMission.PreviousClass2 = Class2Results.WeightResults.FerryMission;
%         Class2Results.WeightResults.FerryMission.Range = MissionResults.Ferry.Range.Standard;
%         Class2Results.WeightResults.FerryMission.FM = MissionResults.Ferry.FuelBurn.Total;
%         TOM = OEM + MissionResults.Ferry.FuelBurn.Total;
%         ZFM = OEM;
%         Class2Results.WeightResults.FerryMission.TOM = TOM;
%         Class2Results.WeightResults.FerryMission.FFMission = MissionResults.Ferry.FuelFractions.Standard.Mission;
%         Class2Results.WeightResults.FerryMission.FFTotal =  MissionResults.Ferry.FuelFractions.Total;
%         if isfield(MissionResults.Ferry.FuelBurn,'Extended')
%             Class2Results.WeightResults.FerryMission.FFReserve = MissionResults.Ferry.FuelFractions.Extended.ReserveFuel;
%             Class2Results.WeightResults.FerryMission.Extended = true;
%         end
%         
%         % Assign the inputs to the modules in previous loop
% %         WingThrustInput.WeightResults = Class2Results.WeightResults;
% %         WingThrustInput.MaxSpanConstraintActive = true;
%         GeometryInput.WeightResults = Class2Results.WeightResults;
%         
%         Class2Input.WeightResults = Class2Results.WeightResults;
%         Class2Input.MissionAnalysisFF = true;
%         Class2Input.FFcorrection = FFcorrection;
%         Class2Input.deltaFF = deltaFF;
%         Class2Input.rangeMissAnalysis = rangeMissAnalysis;
%         
%         FFs.MA(j) = MissionResults.Harmonic.FuelFractions.Total;
%         Errors.MA(j) = abs(MTOMs.MA(j) - MTOMs.C2(i))/MTOMs.C2(i);
%         
%         CleanCLres = obj.Controller.getModuleResults('CleanCLmax');
%         obj.Aircraft.PerformanceParameters.CLmaxClean = CleanCLres.CLmax;
%         
%         obj.plotConvergence(i,MAlog,C25log,FigureHandle,MTOMs,FFs,Errors,Parameters);
%         
%         % reset the class 2 convergence trigger
%         Class2trigger = true;
%         obj.Aircraft.PreliminarySizingCompleted = true;
%         %%% end of analysis loop
%         
%         if Errors.MA(j) < tolerances(2)
%             %             keyboard
%         end
%     end
%     
    if ~runIteration
        break
    end
    
    %% Start of Class 2.5 loop
    % switch the class 2.5 trigger off since modules will now run and will only run again if error is infeasible
    Class25Trigger = false;
    C25log(i) = true;
    k = k+1;
    
    useFem = obj.Controller.getSetting('UseFemWingWeight');
    if ~isnan(useFem) && useFem
        obj.Controller.runModule('FemWingWeightQ');
        WingRes = obj.Controller.getModuleResults('FemWingWeightQ');
        
        % when fem is called, automatically the AeroPropulsiveLoad is ran
        % in addition, run the AeroPropulsiveDeltas to gt delta CL,CD due
        % to propeller(s)
        obj.Controller.runModule('AeroPropulsiveDeltas');
        AeroPropulsiveDeltasResults = obj.Controller.getModuleResults('AeroPropulsiveDeltas');
        Class1HybridInput.Deltas = AeroPropulsiveDeltasResults;
        
        
%     elseif strcmp(obj.Aircraft.Type, 'Prandtl')
%         obj.Controller.runModule('ClosedWingWeight');
%         WingRes = obj.Controller.getModuleResults('ClosedWingWeight');
    else
        obj.Controller.runModule('EMWETWeight');
        WingRes = obj.Controller.getModuleResults('EMWETWeight');
    end
    obj.Controller.runModule('FuselageWeightEstimation');
    
    FusRes = obj.Controller.getModuleResults('FuselageWeightEstimation');
    
    FieldNames = fieldnames(WingRes);
    for n = 1:length(FieldNames)
        Class2Results.WeightResults.Parts.(FieldNames{n}).Mass = WingRes.(FieldNames{n}).Mass;
    end
    
    FusMass = FusRes.Mass;
    
    Class2Results.WeightResults.Parts.Fuselage.Mass = FusMass;
    
    Totals = GeometryEstimation.sumMassesCG(Class2Results.WeightResults.Parts);
    OEMnew = Totals.Mass;
    Class2Results.WeightResults.OEM = OEMnew;
    
    % adjust harmonic masses with new Fuselage and Wing mass
    PM = obj.Aircraft.Requirements.PayloadMass;
    Class2Results.WeightResults.HarmonicMission.MTOM = (OEMnew+PM)/(1-Class2Results.WeightResults.HarmonicMission.FFTotal);
    Class2Results.WeightResults.HarmonicMission.FM = Class2Results.WeightResults.HarmonicMission.MTOM*Class2Results.WeightResults.HarmonicMission.FFTotal;
    
    for n = 1:length(Class2Results.WeightResults.InputMissions)
        PMinput = obj.Aircraft.MissionRequirements.Mission{n}.PayloadMass;
        TOM = (OEMnew + PMinput)/(1-Class2Results.WeightResults.InputMissions{n}.FFTotal);
        Class2Results.WeightResults.InputMissions{n}.TOM = TOM;
        Class2Results.WeightResults.InputMissions{n}.FM = Class2Results.WeightResults.InputMissions{n}.FFTotal*TOM;
    end
    
    
    % Assign the inputs to the modules in previous loop
%     WingThrustInput.WeightResults = Class2Results.WeightResults;
    GeometryInput.WeightResults = Class2Results.WeightResults;
    Class2Input.WeightResults = Class2Results.WeightResults;
    Class1HybridInput.WeightResults = Class2Results.WeightResults;
    Class2Input.UseClass25 = true;
    
    MTOMs.C25(k) = Class2Results.WeightResults.HarmonicMission.MTOM;
%     Errors.C25(k) = abs((MTOMs.C25(k)-MTOMs.MA(j))/MTOMs.MA(j));
    Errors.C25(k) = abs((MTOMs.C25(k)-MTOMs.C2(i))/MTOMs.C2(i));
    
    obj.plotConvergence(i,MAlog,C25log,FigureHandle,MTOMs,FFs,Errors,Parameters);
    
    Class2trigger = true;
    AnalysisTrigger = true;
    
    % When convergence reaches the end state, sharpen the tolerances
    if Errors.C25(k)<tolerances(3)
        tolerances = DCtolerances;
     %    keyboard;
    end
    
end

% Store design convergence state for restartConvergence.m
obj.Class1HybridInput = Class1HybridInput;
obj.GeometryInput = GeometryInput;
obj.Class2Input = Class2Input;

PlotTool.addPlot(FigureHandle,'Design Convergence',class(obj));

end
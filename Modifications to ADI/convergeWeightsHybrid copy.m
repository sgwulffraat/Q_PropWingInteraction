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
Class1HybridInput       = obj.Class1HybridInput;
GeometryInput           = obj.GeometryInput;
Class2Input             = obj.Class2Input;

% default triggers
Class2trigger           = true;      % class 2 convergence only needs to run if the error is infeasible
Class25Trigger          = true;     % class 2.5 needs to always run since modules have not been run earlier

maxIters                = obj.Controller.getSetting('DCmaxIterations');

% Tolerances [C2, MA, C25, Sh/S]
DCtolerances            = obj.Controller.getSetting('DCtolerances');
tolerances              = DCtolerances;

% Loop counters
idx                     = 0;
k                       = 0;

% Force stop the convergence after n iterations, regardless of the error
stopafterniterations = inf;

runIteration = true;			
Errors.C2(1) = inf;
Errors.ShS(1) = inf;
obj.Controller.runModule('Database');

while (Class25Trigger || Errors.C25(k) > tolerances(3) ) && runIteration
    while (Class2trigger || Errors.C2(idx) > tolerances(1) || Errors.ShS(idx) > tolerances(4)) && runIteration
        % switch the class 2 trigger off
        Class2trigger               = false;
        idx                         = idx + 1;
        obj.Controller.Iteration    = idx;
        % if testing, do print iteration number, to be able to
        % follow convergence of test case
        if any(arrayfun(@(s) strcmp(s.file, "mainTest.m"), dbstack))
            fprintf('=== Starting iteration %.0f ===\n',idx);
        else
            obj.showMessage(sprintf('\n\n=== Starting iteration %.0f ===\n',idx));
        end
        if idx>maxIters
            fprintf('Design Convergence did not converge after %i iterations.\n', idx-1);
                response = input('Do you want to continue 5 more iterations? [y/n]','s');
                if strcmpi(response,'y')
                    maxIters = maxIters+5;
                else
                    runIteration = false;
                    break
                end
        end

        if idx > obj.Controller.Settings.stopafterniterations
            runIteration = false;
            break
        end
        
        % Class 1 section (only runs until mission analysis whereafter it must not adjust the FF)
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

        if strcmpi(obj.Aircraft.Type,'BlendedWingBody') && Errors.C2(end)<0.02
            obj.Controller.runModule('BWBaero');
        end
        
        % results of class 2 weight using updated input MTOM and geometry
        Class2Results.WeightResults     = obj.Controller.getModuleResults('Class2WeightEstimation');
        DragPolarResults                = obj.Controller.getModuleResults('DragModule');
        MTOMs.C2(idx)                   = Class2Results.WeightResults.HarmonicMission.MTOM;
        FFs.C2(idx)                     = Class2Results.WeightResults.HarmonicMission.FFTotal;
                    
        if Class25Trigger
            % store MTOM from previous run if class 1 was run
            Class1Results.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
            MTOMs.C1(idx)               = Class1Results.WeightResults.HarmonicMission.MTOM;
            FFs.C1(idx)                 = Class1Results.WeightResults.HarmonicMission.FFTotal;               
            % Error C2 with C1
            Errors.C2(idx)              = abs(MTOMs.C2(idx)-MTOMs.C1(idx))/MTOMs.C1(idx);
            Class1HybridInput           = Class2Results;
        else
            % store MTOM from previous run if class 1 was run
            Class1Results.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
            MTOMs.C1(idx)               = Class1Results.WeightResults.HarmonicMission.MTOM;
            FFs.C1(idx)                 = Class1Results.WeightResults.HarmonicMission.FFTotal;               
            % Error C2 with C1
            Errors.C2(idx)              = abs(MTOMs.C2(idx)-MTOMs.C1(idx))/MTOMs.C1(idx);
            
            %use wing and fuselage from class 2.5
            if obj.Controller.Settings.runwingclass25
                FieldNames = fieldnames(WingRes);
                for n = 1:length(FieldNames)
                    Class2Results.WeightResults.Parts.(FieldNames{n}).Mass = WingRes.(FieldNames{n}).Mass;
            end
            end
            if obj.Controller.Settings.runfuselageclass25
                FusMass = FusRes.Mass; 
                Class2Results.WeightResults.Parts.Fuselage.Mass = FusMass;
            end
            % Assign the inputs to the modules; taking results from
            % previous run => with better estimates from class 2.5 (is
            % already taken care of in part results of class 2 using UseClass25 flag)
            %make sure to update OEM as well for class1hybrid input!
            Totals = GeometryEstimation.sumMassesCG(Class2Results.WeightResults.Parts);
            OEMnew = Totals.Mass;
            Class2Results.WeightResults.OEM = OEMnew;
            
            % Assign the inputs to the modules in previous loop 
            Class2Input.WeightResults = Class2Results.WeightResults;
            Class1HybridInput         = Class2Results;
            GeometryInput.WeightResults         = Class2Results.WeightResults;

                
        end
        
        Class1HybridInput.DragMethod                = 'Analytical';
        Class1HybridInput.CDmin                     = DragPolarResults.CDmin;
        Class1HybridInput.CLmin                     = DragPolarResults.CLmin;
        Class1HybridInput.SpanEfficiency            = mean(DragPolarResults.eCruise);
        obj.Aircraft.PerformanceParameters.LDmax    = DragPolarResults.LDmax;
      
        %check convergence on horizontal stabiliser (on which fuselage mass is very dependent)
        if obj.Controller.Settings.runhse
            obj.Controller.removeModuleInput('HorizontalStabilityEstimation');
            obj.Controller.writeModuleInput('HorizontalStabilityEstimation',Class2Results);
            obj.Controller.runModule('HorizontalStabilityEstimation');
            ShSlog(idx)         = true;
            ShS(idx)            = obj.Controller.getModuleResults('HorizontalStabilityEstimation');
            ldx                 = find(ShS);
            MTOMs.ShS(idx)      = MTOMs.C2(idx);
            if length(ldx) > 1
                Errors.ShS(idx) = abs((ShS(ldx(end))-ShS(ldx(end-1)))/ShS(ldx(end-1)));
            else
                Errors.ShS(idx) = NaN;    
            end                
        else
            ShSlog(idx) = false;               
            Errors.ShS(idx) = NaN;    
        end
           
	    Parameters.LD(idx+1) = DragPolarResults.LDmax;
        if isfield(obj.Aircraft.PerformanceParameters,'SFC')
            Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.SFC;
        else
            Parameters.SFC(1) = obj.Aircraft.PerformanceParameters.BSFC/1000;
        end                      
	       
        MAlog(idx) = false;
        C25log(idx) = false;
        obj.plotConvergence(idx,MAlog,C25log,ShSlog,FigureHandle,MTOMs,FFs,Errors,Parameters);
        
        %%% end of the class 2 loop
	    obj.Controller.showFigures
    end

    if ~runIteration
        break
    end
    
    %% Start of Class 2.5 loop
    % switch the class 2.5 trigger off since modules will now run and will only run again if error is infeasible
    Class25Trigger = false;
    C25log(idx) = true;
    k = k+1;
    
    if obj.Controller.Settings.runwingclass25
    useFem = obj.Controller.getSetting('UseFemWingWeight');
        if ~isnan(useFem) && useFem
            obj.Controller.runModule('FemWingWeight');
            WingRes = obj.Controller.getModuleResults('FemWingWeight');
        elseif strcmp(obj.Aircraft.Type, 'Prandtl')
            obj.Controller.runModule('ClosedWingWeight');
            WingRes = obj.Controller.getModuleResults('ClosedWingWeight');
        else
            obj.Controller.runModule('EMWETWeight');
            WingRes = obj.Controller.getModuleResults('EMWETWeight');
        end
    end
    
    if obj.Controller.Settings.runfuselageclass25
        obj.Controller.runModule('FuselageWeightEstimation');
        FusRes = obj.Controller.getModuleResults('FuselageWeightEstimation');
    end
    
    if obj.Controller.Settings.runwingclass25
        FieldNames = fieldnames(WingRes);
        for n = 1:length(FieldNames)
            Class2Results.WeightResults.Parts.(FieldNames{n}).Mass = WingRes.(FieldNames{n}).Mass;
        end
    end
    
    if obj.Controller.Settings.runfuselageclass25
        FusMass = FusRes.Mass; 
        Class2Results.WeightResults.Parts.Fuselage.Mass = FusMass;
    end
    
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
    GeometryInput.WeightResults = Class2Results.WeightResults;
    Class2Input.WeightResults = Class2Results.WeightResults;
    Class1HybridInput.WeightResults = Class2Results.WeightResults;
    Class2Input.UseClass25 = true;
    
    MTOMs.C25(k) = Class2Results.WeightResults.HarmonicMission.MTOM;
    Errors.C25(k) = abs((MTOMs.C25(k)-MTOMs.C2(idx))/MTOMs.C2(idx));
    
    obj.plotConvergence(idx,MAlog,C25log,ShSlog,FigureHandle,MTOMs,FFs,Errors,Parameters);
    
    Class2trigger = true;
   % % When convergence reaches the end state, sharpen the tolerances
   % if Errors.C25(k)<tolerances(3)
   %     tolerances = DCtolerances;
   %  %    keyboard;
   % end
end


% Store design convergence state for restartConvergence.m
obj.Class1HybridInput = Class1HybridInput;
obj.GeometryInput = GeometryInput;
obj.Class2Input = Class2Input;

PlotTool.addPlot(FigureHandle,'Design Convergence',class(obj));

end
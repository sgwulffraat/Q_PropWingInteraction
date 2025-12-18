function run(obj)
%RUN Performs a Class II weight estimation with Raymer, GD or Torenbeek's
%method (D. Decloedt, 2015)

% Get weight results
if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput,'WeightResults')
    obj.WeightResults = obj.ModuleInput.WeightResults;
else
    if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
       obj.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
       if ~isfield(obj.WeightResults,'WS')
          %hybrid config but not hybrid controller!
          obj.WeightResults = obj.Controller.getModuleResults('Class1WeightEstimation');         
       end
    else
        obj.WeightResults = obj.Controller.getModuleResults('Class1WeightEstimation');
    end
end

% Set-up variables for CLASS II converging on its own
prevMTOM = 0;
currMTOM = obj.WeightResults.HarmonicMission.MTOM;
n_iter = 1;
Toll = obj.Controller.getSetting('DCtolerances');

EngineParts = obj.Aircraft.findPart('Engine',true);

%% Core of the Class II Weight Estimation:
% The MTOW determined with this method is to be converged upon itself
% before being passed back to geometrical sizing modules

MaxIter = 20;
obj.Results = struct;
obj.EmpiricalCG = true;

while abs(currMTOM/prevMTOM - 1) > Toll(1)
    %fprintf('Class 2 Weight Estimation: Iteration %d, error in MTOM: %f \n', n_iter, currMTOM/prevMTOM - 1);
    n_iter = n_iter + 1;
    EngineFlag = false;
    if n_iter > MaxIter
        warning(strcat(['ClassIIWeightEstimation did not converge in ', num2str(MaxIter), ' iterations']))
        break
    end
    prevMTOM = currMTOM;
    
    AllParts = obj.Aircraft.findPart('AllParts');
    % expand boxwing in its components
    remove = [];
    hasBoxWing = false;
    for i = 1:length(AllParts)
        if isa(AllParts{i},'BoxWing')
            hasBoxWing = true;
            [~,~,~,Components] = AllParts{i}.getGeometry;
            remove = [remove i];
            AllParts = [AllParts Components];
        end
    end
    
    % extract winglets
    for i = 1:length(AllParts)
        if isa(AllParts{i},'Wing') && AllParts{i}.Winglets
            AllParts = [AllParts num2cell(AllParts{i}.Winglet)];
            %             [~,~,~,Winglets] = AllParts{i}.getWingletGeometry;
            %             AllParts = [AllParts num2cell(Winglets)];
        end
    end
    
    AllParts(remove) = [];
    
    % check for BWB, if so engine mass needs to be calculated before fuselage mass
    if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
        for m = 1:length(AllParts)
            if isa(AllParts{m},'Fuselage')
                idxFus = m;
            elseif isa(AllParts{m},'Engine') && exist('idxFus','var')
                temp = AllParts{idxFus};
                AllParts{idxFus} = AllParts{m};
                idxFus = m;
                AllParts{m} = temp;
            end
        end
    end
    
    N = length(AllParts);
    obj.HasCargo = false;
    
    Method = obj.Controller.getSetting('C2WeightMethod');
    
    % Calculate part weights per method
    CurrentMethod = Method;
    methodResult = struct;   
    wingGroupResult = struct;
    for i = 1:N
        CurrentPart = AllParts{i};
        partResult = struct;
        wingGroup = struct;
        calc = false;
        switch class(CurrentPart)
            case 'Wing'
                switch CurrentPart.Type
                    case 'MainWing'
                        if obj.ModuleInput.UseClass25
                            if strcmp(CurrentPart.Name,'FrontWing')
                                partResult = obj.ModuleInput.WeightResults.Parts.FrontWing;
                            elseif strcmp(CurrentPart.Name,'RearWing')
                                partResult = obj.ModuleInput.WeightResults.Parts.RearWing;
                            else
                                partResult = obj.ModuleInput.WeightResults.Parts.MainWing;
                            end
                        elseif strcmpi(obj.Aircraft.Type,'BlendedWingBody')
                            partResult = obj.getBWBairframeWeight(CurrentPart);
                        else
                            partResult = obj.getMainWingWeight(CurrentPart,CurrentMethod);
                            if hasBoxWing
                                % Based on FemWingWeight output of Parsifal SD320
                                partResult.Mass = 0.48 * partResult.Mass;
                            end
                        end
                        wingGroup = partResult;
                    case 'Winglet' % No winglet weight
                        partResult.Mass = 0;
                        partResult.CG = [0 0 0];
                    otherwise
                        partResult = obj.getWingWeight(CurrentPart,CurrentMethod); %for wing types; vertical and horizontal
                end
                calc = true;
                
            case 'Fuselage'
                if obj.ModuleInput.UseClass25 && obj.Controller.getSetting('EnableFWE')
                    partResult = obj.ModuleInput.WeightResults.Parts.Fuselage;
                elseif strcmpi(obj.Aircraft.Type,'BlendedWingBody')
                    [partResult,FusMassBreakdown] = obj.getBWBairframeWeight(CurrentPart,methodResult);
                else
                    partResult = obj.getFuselageWeight(CurrentPart,CurrentMethod);
                end
                if ~isempty(CurrentPart.CargoBays)
                    obj.HasCargo = true;
                end
                calc = true;
                
                
            case 'Engine'
                partResult = obj.getEngineWeight(CurrentPart,CurrentMethod);
                if strcmp(removeSpaces(CurrentPart.Location),'MainWing')
                    wingGroup = partResult;
                end
                calc = true;               
                
                
                % Parts which are not yet implemented in the method
            case 'MultiBubbleFuselage'
                partResult.Mass = 0;
                partResult.CG = [0 0 0];
                calc = true;
            case 'Connector'
                if obj.ModuleInput.UseClass25
                    partResult = obj.ModuleInput.WeightResults.Parts.(removeSpaces(CurrentPart.Name));
                else
                    partResult.Mass = 0.0811 * (methodResult.FrontWing.Mass + methodResult.RearWing.Mass);
                    partResult.CG = CurrentPart.getCG;
                end
            calc = true;
            
            case 'DorsalFin'
                partResult.Mass = 50;
                partResult.CG = CurrentPart.Position;
                calc = true;
        end
        if calc
            methodResult.(removeSpaces(CurrentPart.Name)) = partResult;
            if ~isempty(fieldnames(wingGroup))
                wingGroupResult.(removeSpaces(CurrentPart.Name)) = wingGroup;
            end
        end
    end
        % Create the results for the various parts
        obj.MethodResults.Parts = methodResult;
        obj.WingGroupResults.Parts = wingGroupResult;
        
        % Add Fixed Equipment/Systems
        [obj.MethodResults.Parts.Systems] = ...
            obj.getFixedEquipmentWeight(CurrentMethod);
        
        % Determine Operational Items Weight
        OperationalItemsResults = obj.getOperationalItems;        
        
        % Add Furnishing
        obj.MethodResults.Parts.Furnishing = ...
            obj.getFurnishingWeight(CurrentMethod,OperationalItemsResults);
    
    %add hybrid electric items:
    %cables, cooling of E-motors/generators, inverters and other power
    %electronics (PMAD)
    if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
        if ~strcmpi(obj.Aircraft.ConfigurationParameters.HybridConfiguration, 'conventional')
             [hybridParts, hybridElectOnWing] = obj.getHybridElectricItems();
%             
            % Add the Landing Gear Weight
            obj.MethodResults.Parts = ...
            mergeStructs(obj.MethodResults.Parts, ...
            hybridParts);
            obj.WingGroupResults.Parts = ...
            mergeStructs(obj.WingGroupResults.Parts, ...
            hybridElectOnWing);
        end       
    end


    
    % Add operational items
    obj.MethodResults.Parts.OperationalItems = ...
        OperationalItemsResults;
    
    % Determine Landing Gear Weight
    [landingGearResults, gearOnWing] = obj.getLandingGearWeight;
    
    % Add the Landing Gear Weight
    obj.MethodResults.Parts = ...
        mergeStructs(obj.MethodResults.Parts, ...
        landingGearResults);
    obj.WingGroupResults.Parts = ...
        mergeStructs(obj.WingGroupResults.Parts, ...
        gearOnWing);
    
    % add the container empty mass to OEM
    obj.MethodResults.Parts = ...
        mergeStructs(obj.MethodResults.Parts,obj.getContainerWeight);
    
    % Determine the EOM for the different methods.
    
    % Determine which method lies the closest and use those results
    obj.MethodResults.Method = Method;
    obj.Results.Parts = obj.MethodResults.Parts;
    totals_old = GeometryEstimation.sumMassesCG(obj.Results.Parts);
    TotalWingGroup_old = GeometryEstimation.sumMassesCG(obj.WingGroupResults.Parts);

    % Improved CG estimation and Weight Distribution for Loads estimation
    % Module
    [obj.WingGroupResults.Parts.MainWing, obj.Results.Parts] = WeightDistribution(obj, obj.Results.Parts);
    obj.EmpiricalCG = false;
    
    % Sum parts to give Aircraft OEM and OEM CG - WingGroup parts also summed
    totals = GeometryEstimation.sumMassesCG(obj.Results.Parts);
    TotalWingGroup = GeometryEstimation.sumMassesCG(obj.WingGroupResults.Parts);
    obj.Results.WingGroup = TotalWingGroup;
    
    OEM= totals.Mass;    
    OEM_CG = totals.CG;
    
    if strcmp(obj.Aircraft.Type,'BlendedWingBody')
        OEM_CG = 0.9*OEM_CG;
    end
    
    obj.Results.OEM_CG = OEM_CG;
    obj.Results.OEM = OEM;
    
    % Assign the location of CG of the fuel when full fuel volume
    GeometryResults = obj.Controller.getModuleResults('GeometryEstimation');
    FuelCG = GeometryResults.FuelGeometric.TotalCG;
    obj.Results.Fuel_CG = FuelCG;
    
    % Perform class 2 mission sizing
    % estimate mission masses and resize harmonic mission if needed
    obj.missionEstimationClassII(OEM)
    
    % Update current MTOM and print error of the iteration
    currMTOM = obj.Results.HarmonicMission.MTOM;
    fprintf('Iteration %d: MTOM = %.2ft (%.2f%%), OEM = %.2ft.\n', n_iter-1,currMTOM/1e3, (currMTOM/prevMTOM - 1)*100,OEM/1e3);
    
    % Store the results in the Weight Results for a new run
    obj.WeightResults.HarmonicMission = obj.Results.HarmonicMission;
    obj.WeightResults.OEM = obj.Results.OEM;
    
    % Update CG range for landing gear sizing
    obj.Results.CGground = obj.getAircraftCG(OEM,OEM_CG);
end

%% Aircraft CG range diagram
[CGground,CGfly,EndCG,MissionCG,CGFuelFit,HarmonicCargoData, CGlimits] = obj.getAircraftCG(OEM,OEM_CG);
obj.Results.CGground = CGground;
obj.Results.CGfly = CGfly;
obj.Results.MissionCG = MissionCG;
obj.Results.TotalCGHarmonic = EndCG;
obj.Results.HarmonicCargoData = HarmonicCargoData;
obj.Results.CGlimits = CGlimits;
obj.CGFuelFit = CGFuelFit;

obj.showMessage(['MTOM = ' num2str(round(obj.Results.HarmonicMission.MTOM/1e3,2)) 't']);
obj.Aircraft.WeightMethod = 'Class2WeightEstimation';
obj.plot;

        obj.Controller.getFigure(143);
        clf
        hold on
        res = obj.MethodResults.Parts;
        fld = fields(res);
        leg = [];
        markers = [repmat('x',[1,7]) repmat('o',[1,7]) repmat('s',[1,7]) repmat('*',[1,7]) repmat('d',[1,7]) repmat('p',[1,7]) repmat('h',[1,7]) repmat('^',[1,7]) repmat('<',[1,7]) repmat('>',[1,7]) repmat('v',[1,7]) repmat('+',[1,7]) repmat('.',[1,7])];
        plotted = 1;
        for u =1:length(fld)
            if isfield(res.(fld{u}),'CG')
                plotlist(res.(fld{u}).CG,markers(plotted))
                plotted = plotted +1;
                leg = [leg; fld(u)];
            else
                res2 = res.(fld{u});
                fld2 = fields(res2);
                for v = 1:length(fld2)
                    plotlist(res2.(fld2{v}).CG,markers(plotted))
                    plotted = plotted +1;
                    leg = [leg; fld2(v)];
                end
            end
        end
        plotlist(obj.Results.OEM_CG,'rp')
        leg = [leg;{'OEM'}];
        legend(leg);
        title('CG locations of components')
        ylim([-20 20]);
        hold off
try
    if strcmp(obj.Aircraft.Type,'BlendedWingBody')
        fus = obj.Aircraft.findPart('Fuselage');
        wing = obj.Aircraft.findPart('MainWing');
        [x,y,z] = wing.outerPoints;
        obj.Controller.getFigure(43);
        hold off
        plot(fus.LEcurve(:,1),fus.LEcurve(:,2),'k')
        hold on
        plot(fus.TEcurve(:,1),fus.TEcurve(:,2),'k')
        plot(x,y,'k')
        plot(x',y','k')
        res = obj.MethodResults.Parts;
        fld = fields(res);
        leg = repmat({'line'},[6,1]);
        markers = [repmat('x',[1,7]) repmat('o',[1,7]) repmat('s',[1,7]) repmat('*',[1,7]) repmat('d',[1,7]) repmat('p',[1,7]) repmat('h',[1,7]) repmat('^',[1,7]) repmat('<',[1,7]) repmat('>',[1,7]) repmat('v',[1,7]) repmat('+',[1,7]) repmat('.',[1,7])];
        plotted = 1;
        for u =1:length(fld)
            if isfield(res.(fld{u}),'CG')
                plotlist(res.(fld{u}).CG,markers(plotted))
                plotted = plotted +1;
                leg = [leg; fld(u)];
            else
                res2 = res.(fld{u});
                fld2 = fields(res2);
                for v = 1:length(fld2)
                    plotlist(res2.(fld2{v}).CG,markers(plotted))
                    plotted = plotted +1;
                    leg = [leg; fld2(v)];
                end
            end
        end
        plotlist(obj.Results.OEM_CG,'rp')
        leg = [leg;{'OEM'}];
        title('CG locations of components')       
        legend(leg);
    end
catch
end
run@AnalysisModule(obj);
end

function missionEstimationClassII(obj,OEM)
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    %means we can directly use the results from the hybrid class 1 mission
    %analysis
        if isfield(obj.ModuleInput,'MissionAnalysisResults')
%         FFStartUp = obj.Controller.getSetting('FFStartUp');
%         FFTaxi = obj.Controller.getSetting('FFTaxi');

        results = obj.ModuleInput.MissionAnalysisResults;
        missionCount = length(results.InputMissions);
        for i = 1:missionCount
            PLM = obj.WeightResults.InputMissions{i}.PLM;
            WfStart = results.InputMission{i}.WfStart;
            ZFM = OEM+PLM;
            FM = results.InputMissions{i}.FuelBurn.Total;
            TOM = OEM + PLM + FM;

            obj.Results.InputMissions{i}.MissionName = obj.WeightResults.InputMissions{i}.MissionName;
            obj.Results.InputMissions{i}.TOM = TOM;
            obj.Results.InputMissions{i}.PLM  = PLM;
            obj.Results.InputMissions{i}.FM   = FM;

            obj.Results.InputMissions{i}.ZFM  = ZFM;
            obj.Results.InputMissions{i}.MRM  = TOM +WfStart;
            resFuelMass = obj.WeightResults.InputMissions{i}.FFReserve*ZFM;
            obj.Results.InputMissions{i}.FFTotal = (TOM-OEM-PLM)/TOM;
            obj.Results.InputMissions{i}.FFMission = (TOM-OEM-PLM-resFuelMass)/TOM;
            obj.Results.InputMissions{i}.FFReserve =obj.WeightResults.InputMissions{i}.FFReserve;
        end

        PLM = obj.Aircraft.Requirements.PayloadMass;
        ZFM = OEM + PLM;
        WfStart = results.Harmonic.WfStart;
        FM = results.Harmonic.FuelBurn.Total;
        MTOM = ZFM + FM;
        HarmResFuelMass = obj.WeightResults.HarmonicMission.FFReserve * ZFM;
        range = obj.Aircraft.Requirements.Range;

        obj.Results.HarmonicMission.MTOM = MTOM;
        obj.Results.HarmonicMission.PLM  = PLM;
        obj.Results.HarmonicMission.FM   = FM;
        obj.Results.HarmonicMission.ZFM  = ZFM;
        
        obj.Results.HarmonicMission.MRM  = MTOM + WfStart;
        obj.Results.HarmonicMission.DLM  = OEM+PLM+HarmResFuelMass;
        MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');
        if isnan(MLMratio)
            obj.Results.HarmonicMission.MLM  = (0.2 + 0.9 * exp(-km2nm(range))) * (MTOM - ZFM) + ZFM;   % Torenbeek, p.275
        else
            obj.Results.HarmonicMission.MLM = MLMratio*MTOM;
        end

        obj.Results.HarmonicMission.Range = range;
        obj.Results.HarmonicMission.FFTotal     = (MTOM-OEM-PLM)/MTOM;        % Wf_total / W_to
        obj.Results.HarmonicMission.FFMission   = (MTOM-OEM-PLM-HarmResFuelMass)/MTOM;      % Wf_mission / W_to
        obj.Results.HarmonicMission.FFReserve   = HarmResFuelMass/ZFM;          % Wf_res / W_to  
        
        else
            %already constructed in class 1 and no better mission analysis
            %performed; but OEM has been updated!
            C1Results = obj.Controller.getModuleResults('Class1Hybrid');
            missionCount = length(C1Results.InputMissions);
            
            PLM = C1Results.HarmonicMission.PLM;
            ZFM = OEM + PLM;
            oldMTOM = C1Results.HarmonicMission.MTOM;
            FM = C1Results.HarmonicMission.FFTotal*oldMTOM;
            MTOM = ZFM + FM;
            oldRamp = C1Results.HarmonicMission.MRM;
            oldMLM = C1Results.HarmonicMission.MTOM;

            
            HarmResFuelMass = C1Results.HarmonicMission.FFReserve * ZFM;
            range = obj.Aircraft.Requirements.Range;

            obj.Results.HarmonicMission.MTOM = MTOM;
            obj.Results.HarmonicMission.PLM  = PLM;
            obj.Results.HarmonicMission.FM   = FM;
            obj.Results.HarmonicMission.ZFM  = ZFM;
            obj.Results.HarmonicMission.MRM  = MTOM +oldRamp - oldMTOM;
            obj.Results.HarmonicMission.DLM  = OEM+PLM+HarmResFuelMass;
            
            MLMratio = (oldMLM/oldMTOM);
            obj.Results.HarmonicMission.MLM = MLMratio*MTOM;


            obj.Results.HarmonicMission.Range = range;
            obj.Results.HarmonicMission.FFTotal     = (MTOM-OEM-PLM)/MTOM;        % Wf_total / W_to
            obj.Results.HarmonicMission.FFMission   = (MTOM-OEM-PLM-HarmResFuelMass)/MTOM;      % Wf_mission / W_to
         	obj.Results.HarmonicMission.FFReserve   = HarmResFuelMass/ZFM;          % Wf_res / W_to 
                                    
            obj.Results.HarmonicMission.MBat = C1Results.HarmonicMission.MBat; 
            obj.Results.HarmonicMission.MFuel = C1Results.HarmonicMission.MFuel;   
            obj.Results.HarmonicMission.FFbat = C1Results.HarmonicMission.MBat/MTOM;
            obj.Results.HarmonicMission.FFfuel = C1Results.HarmonicMission.MFuel/MTOM;
                  
            obj.Results.InputMissions = C1Results.InputMissions;
        end
else
    if isfield(obj.ModuleInput,'MissionAnalysisResults')
        FFStartUp = obj.Controller.getSetting('FFStartUp');
        FFTaxi = obj.Controller.getSetting('FFTaxi');

        results = obj.ModuleInput.MissionAnalysisResults;
        missionCount = length(results.InputMissions);
        for i = 1:missionCount
            PLM = obj.WeightResults.InputMissions{i}.PLM;
            ZFM = OEM+PLM;
            FM = results.InputMissions{i}.FuelBurn.Total;
            TOM = OEM + PLM + FM;

            obj.Results.InputMissions{i}.MissionName = obj.WeightResults.InputMissions{i}.MissionName;
            obj.Results.InputMissions{i}.TOM = TOM;
            obj.Results.InputMissions{i}.PLM  = PLM;
            obj.Results.InputMissions{i}.FM   = FM;

            obj.Results.InputMissions{i}.ZFM  = ZFM;
            obj.Results.InputMissions{i}.MRM  = TOM / (FFStartUp * FFTaxi);
            resFuelMass = obj.WeightResults.InputMissions{i}.FFReserve*ZFM;
            obj.Results.InputMissions{i}.FFTotal = (TOM-OEM-PLM)/TOM;
            obj.Results.InputMissions{i}.FFMission = (TOM-OEM-PLM-resFuelMass)/TOM;
            obj.Results.InputMissions{i}.FFReserve =obj.WeightResults.InputMissions{i}.FFReserve;
        end

        PLM = obj.Aircraft.Requirements.PayloadMass;
        ZFM = OEM + PLM;
        FM = results.Harmonic.FuelBurn.Total;
        MTOM = ZFM + FM;
        HarmResFuelMass = obj.WeightResults.HarmonicMission.FFReserve * ZFM;
        range = obj.Aircraft.Requirements.Range;
        
        obj.Results.HarmonicMission.MTOM = MTOM;
        obj.Results.HarmonicMission.PLM  = PLM;
        obj.Results.HarmonicMission.FM   = FM;
        obj.Results.HarmonicMission.ZFM  = ZFM;
        obj.Results.HarmonicMission.MRM  = MTOM / (FFStartUp * FFTaxi);
        obj.Results.HarmonicMission.DLM  = OEM+PLM+HarmResFuelMass;
        MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');
        if isnan(MLMratio)
            obj.Results.HarmonicMission.MLM  = (0.2 + 0.9 * exp(-km2nm(range))) * (MTOM - ZFM) + ZFM;   % Torenbeek, p.275
        else
            obj.Results.HarmonicMission.MLM = MLMratio*MTOM;
        end

        obj.Results.HarmonicMission.Range = range;
        obj.Results.HarmonicMission.FFTotal     = (MTOM-OEM-PLM)/MTOM;        % Wf_total / W_to
        obj.Results.HarmonicMission.FFMission   = (MTOM-OEM-PLM-HarmResFuelMass)/MTOM;      % Wf_mission / W_to
        obj.Results.HarmonicMission.FFReserve   = HarmResFuelMass/ZFM;          % Wf_res / W_to  
    else
        % find number of missions defined in Class I weight results
        missionCount = length(obj.WeightResults.InputMissions);
        Engines = obj.Aircraft.findPart('Engine');

        for i=1:missionCount
            PLM(i) = obj.WeightResults.InputMissions{i}.PLM;
            FF(i) = obj.WeightResults.InputMissions{i}.FFTotal;
            TOM(i) = (OEM + PLM(i))/(1-FF(i));
        end

        % Calculate new TOM for each input mission
        if missionCount > 1
            % more than one input mission, harmonic range may need to be re-calculated

            MaxMissTOM = max(TOM);
            [MaxPLM,idx] = max(PLM);
            MaxPLM_MissionName = obj.WeightResults.InputMissions{idx}.MissionName;
            TOM_MPL = (OEM+MaxPLM)/(1-FF(idx));       % Takeoff mass at max payload

            
            % check if harmonic range re-calcuation is required
            if MaxMissTOM > TOM_MPL
                % Case 1 and 2
                obj.showMessage(['Secondary mission critical, changing harmonic range'])
                obj.Aircraft.MissionRequirements.HarmSameInputMission = 'none';
                HarmMTOM = MaxMissTOM;
                HarmPLM = MaxPLM;
                HarmFF = 1-(OEM+HarmPLM)/HarmMTOM;
                HarmZFM = OEM+HarmPLM;
                HarmResFuelMass = obj.WeightResults.InputMissions{idx}.FFReserve*HarmZFM;
                HarmMissFF = (HarmFF*HarmMTOM-HarmResFuelMass)/HarmMTOM;

                for n = 1:length(obj.Aircraft.MissionRequirements.Mission)
                    if strcmp(obj.Aircraft.MissionRequirements.Mission{n}.Name,MaxPLM_MissionName)
                        missReq = obj.Aircraft.MissionRequirements.Mission{n};
                        RangeMPL = missReq.Range;
                        cruiseAlt = missReq.Altitude;
                        cruiseATM = Atmosphere(cruiseAlt);
                        cruiseSpeed = missReq.CruiseSpeed;
                        cruiseMach = missReq.CruiseMach;
                    end
                end

                seaATM = Atmosphere(0);

                relTemp = cruiseATM.Temperature / seaATM.Temperature;           % Relative temperature
                dH_e    = cruiseAlt + cruiseSpeed^2 / 2 / seaATM.Gravity;       % Change in energy height

                % H/g; H = calorific value of fuel converted to m
                H_g = obj.Controller.getSetting('FuelHg') * 1000;
                if isfield(obj.Aircraft.PerformanceParameters,'SFC')
                    cruiseSFC  = obj.Aircraft.PerformanceParameters.SFC;
                elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
                    cruiseBSFC  = obj.Aircraft.PerformanceParameters.BSFC;
                    CruisepropEff = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
                end
                cruiseLD = obj.Aircraft.PerformanceParameters.CruiseLD;

                switch Engines{1}.Type
                    case 'TurboFan' %torenbeek 2013 3.12
                        OEF = 0.2816*cruiseMach/(cruiseSFC/sqrt(relTemp));
                        lostRange = 0.8 * dH_e * cruiseLD;     % ESDU 74018
                    case {'TurboProp','DuctedFan'}
                        %torenbeek cp needs N/s/W for h_g in m
                        OEF = CruisepropEff / ((cruiseBSFC/3600/1000/1000*seaATM.Gravity) * (H_g));
                        lostRange = 0.4 * dH_e * cruiseLD;     % ESDU 77015  %change to 0.4 !!!!!!!1
                end

                rangePar = OEF * cruiseLD;

                HarmRange = ((HarmMissFF*H_g*rangePar)/(1-0.5*HarmMissFF) - lostRange)/1000;

                if isfield(obj.ModuleInput,'FFcorrection')
                    deltaFFanalysis = obj.ModuleInput.deltaFF;
                    xCor = obj.ModuleInput.FFcorrection;
                    deltaFF = (obj.WeightResults.HarmonicMission.FFTotal-HarmFF)/obj.WeightResults.HarmonicMission.FFTotal;
                    yCor = 1;%deltaFF/deltaFFanalysis;
                    %             if deltaFFanalysis > 0
                    HarmRange = obj.ModuleInput.rangeMissAnalysis*(xCor*yCor);
                    %             elseif deltaFFanalysis < 0
                    %                 HarmRange = HarmRange*(deltaFFanalysis/deltaFF);
                    %             end
                    %         HarmRange = HarmRange*deltaFF/(obj.WeightResults.HarmonicMission.FFTotal-HarmFF);
                end

                obj.Aircraft.Requirements.Range = HarmRange;
                obj.Aircraft.Requirements.CargoMass = missReq.CargoMass;
                obj.Aircraft.Requirements.Pax = missReq.Pax;
                obj.Aircraft.Requirements.CruiseMach = cruiseMach;
                obj.Aircraft.Requirements.CruiseSpeed = cruiseSpeed;
                obj.Aircraft.Requirements.Altitude = cruiseAlt;

            elseif MaxMissTOM == TOM_MPL
                obj.showMessage('Harmonic mission changing to input mission')
                HarmMTOM = MaxMissTOM;
                HarmPLM = MaxPLM;
                HarmZFM = OEM+HarmPLM;
                HarmResFuelMass = obj.WeightResults.InputMissions{idx}.FFReserve*HarmZFM;

                for n = 1:length(obj.Aircraft.MissionRequirements.Mission)
                    if strcmp(obj.Aircraft.MissionRequirements.Mission{n}.Name,MaxPLM_MissionName)
                        missReq = obj.Aircraft.MissionRequirements.Mission{n};
                    end
                end
                HarmRange = missReq.Range;
                obj.Aircraft.MissionRequirements.HarmSameInputMission = missReq.Name;
                obj.Aircraft.Requirements.Range = missReq.Range;
                obj.Aircraft.Requirements.CargoMass = missReq.CargoMass;
                obj.Aircraft.Requirements.Pax = missReq.Pax;
                obj.Aircraft.Requirements.CruiseMach = missReq.CruiseMach;
                obj.Aircraft.Requirements.CruiseSpeed = missReq.CruiseSpeed;
                obj.Aircraft.Requirements.Altitude = missReq.Altitude;

            end
        else
            % only one input mission so it is same as harmonic, no re-calculation of range needed
            obj.Aircraft.MissionRequirements.HarmSameInputMission = ...
                obj.Aircraft.MissionRequirements.Mission{1}.Name;
            HarmMTOM = TOM;
            HarmPLM = PLM;
            HarmZFM = OEM+HarmPLM;
            HarmResFuelMass = obj.WeightResults.InputMissions{1}.FFReserve*HarmZFM;
            HarmRange = obj.Aircraft.Requirements.Range;
        end

        % Use input FF for Ramp mass
        FFStartUp = obj.Controller.getSetting('FFStartUp');
        FFTaxi = obj.Controller.getSetting('FFTaxi');

        % Write Harmonic mission mass and OLD fuel results
        obj.Results.HarmonicMission.MTOM = HarmMTOM;
        obj.Results.HarmonicMission.PLM  = HarmPLM;
        obj.Results.HarmonicMission.FM   = HarmMTOM-OEM-HarmPLM;
        HarmZFM = OEM+HarmPLM;
        obj.Results.HarmonicMission.ZFM  = HarmZFM;
        obj.Results.HarmonicMission.MRM  = HarmMTOM / (FFStartUp * FFTaxi);
        obj.Results.HarmonicMission.DLM  = OEM+HarmPLM+HarmResFuelMass;
        MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');
        if isnan(MLMratio)
            obj.Results.HarmonicMission.MLM  = (0.2 + 0.9 * exp(-km2nm(HarmRange))) * (HarmMTOM - HarmZFM) + HarmZFM;   % Torenbeek, p.275
        else
            obj.Results.HarmonicMission.MLM = MLMratio*HarmMTOM;
        end

        obj.Results.HarmonicMission.Range = HarmRange;

        obj.Results.HarmonicMission.FFTotal     = (HarmMTOM-OEM-HarmPLM)/HarmMTOM;        % Wf_total / W_to
        obj.Results.HarmonicMission.FFMission   = (HarmMTOM-OEM-HarmPLM-HarmResFuelMass)/HarmMTOM;      % Wf_mission / W_to
        obj.Results.HarmonicMission.FFReserve   = HarmResFuelMass/HarmZFM;          % Wf_res / W_to

        for i = 1:missionCount
            obj.Results.InputMissions{i}.MissionName = obj.WeightResults.InputMissions{i}.MissionName;
            obj.Results.InputMissions{i}.TOM = TOM(i);
            obj.Results.InputMissions{i}.PLM  = PLM(i);
            obj.Results.InputMissions{i}.FM   = TOM(i)-OEM-PLM(i);
            ZFM(i) = OEM+PLM(i);
            obj.Results.InputMissions{i}.ZFM  = ZFM(i);
            obj.Results.InputMissions{i}.MRM  = TOM(i) / (FFStartUp * FFTaxi);
            InputResFuelMass = obj.WeightResults.InputMissions{i}.FFReserve*ZFM(i);
            obj.Results.InputMissions{i}.FFTotal = (TOM(i)-OEM-PLM(i))/TOM(i);
            obj.Results.InputMissions{i}.FFMission = (TOM(i)-OEM-PLM(i)-InputResFuelMass)/TOM(i);
            obj.Results.InputMissions{i}.FFReserve =obj.WeightResults.InputMissions{i}.FFReserve;
        end
    end
end

%% Determine if the fuel volume of missions fits in available geometric fuel volume

GeometryRes = obj.Controller.getModuleResults('GeometryEstimation');
FMGeom = GeometryRes.FuelGeometric.TotalFM;
% if obj.Aircraft.Parts.Fuselage.FuelTank.HasTank
%     % Size fuselage fuel tank if allFM does not fit yet
%     FusFV = obj.Aircraft.Parts.Fuselage.getFuelVolume;
%     FD = obj.Controller.getSetting('FuelDensity');
%     DesignVolume = (max(allFM)-FMGeom)/FD+FusFV; % Volume to design for, can be negative!
%     obj.Aircraft.Parts.Fuselage.FuelTank.DesignVolume = max(0,DesignVolume);
%     if DesignVolume > FusFV
%         obj.showMessage('Fuel does not fit yet. Resizing fuselage fueltank.')
%     elseif DesignVolume < 0
%         obj.Aircraft.Parts.Fuselage.FuelTank.HasTank = false;
%         obj.showMessage('Fuselage fuel tank removed, no longer needed')
%     end
% else
%     % Recalculate fuel scaling (can be smaller than 1)
%     WTLres = obj.Controller.getModuleResults('WingThrustLoading');
%     WTLinput.FuelTankVolumeConstraint = WTLres.FuelTankVolumeConstraint * max(allFM)/FMGeom;
%     %     WTLinput.FuelTankVolumeConstraint = 1;
%     obj.Controller.writeModuleInput('WingThrustLoading',WTLinput);
%     if WTLinput.FuelTankVolumeConstraint > 1
%         obj.showMessage('Fuel does not fit yet. Resizing wing area.')
%     end
% end

%% Determine the kink and ferry missions
FerryAndKink(obj,FMGeom,OEM)

%% Plot the Payload - Range diagram
PlotPlRange(obj,OEM,HarmResFuelMass,missionCount)

end


function FerryAndKink(obj,FMGeom,OEM)

if ~isfield(obj.ModuleInput,'MissionAnalysisFF') || ~obj.ModuleInput.MissionAnalysisFF
    % Mission analysis has not been run and therefore Class2 methods must be used
    if (FMGeom + OEM) > obj.Results.HarmonicMission.MTOM
        % not all the geometric fuel can be loaded without passing MTOM therefore no kink in PL-Range
        FMferry = obj.Results.HarmonicMission.MTOM-OEM;
        TOMferry = OEM + FMferry;
        PLMferry = 0;
        ZFMferry = OEM+PLMferry;
        FFferry = FMferry/TOMferry;
        [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry);
        FMresFerry = ResFFtomFerry*TOMferry;
        FFresFerry = FMresFerry/ZFMferry;
        KinkRange = FerryRange;
        FMkink = FMferry;
        TOMkink = TOMferry;
        PLMkink = PLMferry;
        ZFMkink = ZFMferry;
        FMresKink = FMresFerry;
        FFkink = FFferry;
        FFresKink = FFresFerry;
        FFmissKink = FFmissFerry;
        
    else
        % kink mission can be calculated
        FMkink = FMGeom;
        TOMkink = obj.Results.HarmonicMission.MTOM;
        PLMkink = TOMkink-OEM-FMkink;
        ZFMkink = OEM+PLMkink;
        FFkink = FMkink/TOMkink;
        [KinkRange,FFmissKink,ResFFtomKink] = RangeCalculation(obj,FFkink);
        FMresKink = ResFFtomKink*TOMkink;
        FFresKink = FMresKink/ZFMkink;
        
        % ferry mission
        FMferry = FMGeom;
        TOMferry = OEM + FMferry;
        PLMferry = 0;
        ZFMferry = OEM + PLMferry;
        FFferry = FMferry/TOMferry;
        [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry);
        FMresFerry = ResFFtomFerry*TOMferry;
        FFresFerry = FMresFerry/ZFMferry;
        
    end
    
else
    % Mission analysis FF and Range are present and are used to refine the range calculation
    
    if (FMGeom + OEM) > obj.Results.HarmonicMission.MTOM
        % not all the geometric fuel can be loaded without passing MTOM therefore no kink in PL-Range
        
        % Results of mission analysis and previous Class 2 for ferry mission
        FerryFFMissAn = obj.WeightResults.FerryMission.FFMission;
        FerryRangeMissAn = obj.WeightResults.FerryMission.Range;
        FerryFFPrev = obj.WeightResults.FerryMission.PreviousClass2.FFMission;
        FerryRangePrev = obj.WeightResults.FerryMission.PreviousClass2.Range;
        
        % Factor relating the mission analysis fuel method and previous class 2 method
        % (used to correct the range calculated here in class 2)
        RangeFactor = FerryRangeMissAn/FerryFFMissAn * FerryFFPrev/FerryRangePrev;
        
        FMferry = obj.Results.HarmonicMission.MTOM-OEM;
        TOMferry = OEM + FMferry;
        PLMferry = 0;
        ZFMferry = OEM+PLMferry;
        FFferry = FMferry/TOMferry;
        if isfield(obj.WeightResults.FerryMission,'Extended') && obj.WeightResults.FerryMission.Extended
            FFresFerry = obj.WeightResults.FerryMission.FFReserve;
            [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry,RangeFactor,FFresFerry,TOMferry,ZFMferry);
        else
            [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry,RangeFactor);
        end
        FMresFerry = ResFFtomFerry*TOMferry;
        FFresFerry = FMresFerry/ZFMferry;
        KinkRange = FerryRange;
        FMkink = FMferry;
        TOMkink = TOMferry;
        PLMkink = PLMferry;
        ZFMkink = ZFMferry;
        FMresKink = FMresFerry;
        FFkink = FFferry;
        FFresKink = FFresFerry;
        FFmissKink = FFmissFerry;
        
    else
        % kink mission can be calculated
        FerryFFMissAn = obj.WeightResults.FerryMission.FFMission;
        FerryRangeMissAn = obj.WeightResults.FerryMission.Range;
        FerryFFPrev = obj.WeightResults.FerryMission.PreviousClass2.FFMission;
        FerryRangePrev = obj.WeightResults.FerryMission.PreviousClass2.Range;
        
        RangeFactor = FerryRangeMissAn/FerryFFMissAn * FerryFFPrev/FerryRangePrev;
        
        FMkink = FMGeom;
        TOMkink = obj.Results.HarmonicMission.MTOM;
        PLMkink = TOMkink-OEM-FMkink;
        ZFMkink = OEM+PLMkink;
        FFkink = FMkink/TOMkink;
        [KinkRange,FFmissKink,ResFFtomKink] = RangeCalculation(obj,FFkink,RangeFactor);
        FMresKink = ResFFtomKink*TOMkink;
        FFresKink = FMresKink/ZFMkink;
        
        FMferry = FMGeom;
        TOMferry = OEM + FMferry;
        PLMferry = 0;
        ZFMferry = OEM + PLMferry;
        FFferry = FMferry/TOMferry;
        if isfield(obj.WeightResults.FerryMission,'Extended') && obj.WeightResults.FerryMission.Extended
            FFresFerry = obj.WeightResults.FerryMission.FFReserve;
            [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry,RangeFactor,FFresFerry,TOMferry,ZFMferry);
        else
            [FerryRange,FFmissFerry,ResFFtomFerry] = RangeCalculation(obj,FFferry,RangeFactor);
        end
        
        FMresFerry = ResFFtomFerry*TOMferry;
        FFresFerry = FMresFerry/ZFMferry;
        
    end
    
end

obj.Results.KinkMission.TOM = TOMkink;
obj.Results.KinkMission.PLM = PLMkink;
obj.Results.KinkMission.ZFM = ZFMkink;
obj.Results.KinkMission.FM = FMkink;
obj.Results.KinkMission.FMres = FMresKink;
obj.Results.KinkMission.FFTotal = FFkink;
obj.Results.KinkMission.FFMission = FFmissKink;
obj.Results.KinkMission.FFReserve = FFresKink;
obj.Results.KinkMission.Range = KinkRange;

obj.Results.FerryMission.TOM = TOMferry;
obj.Results.FerryMission.ZFM = ZFMferry;
obj.Results.FerryMission.FM = FMferry;
obj.Results.FerryMission.FMres = FMresFerry;
obj.Results.FerryMission.FFTotal = FFferry;
obj.Results.FerryMission.FFMission = FFmissFerry;
obj.Results.FerryMission.FFReserve = FFresFerry;
obj.Results.FerryMission.Range = FerryRange;

end

function [Range,MissionFF,ResFF_TOM] = RangeCalculation(obj,FFtotal,RangeFactor,FFres,TOM,ZFM)

cruiseSpeed = obj.Aircraft.Requirements.CruiseSpeed;
cruiseMach = obj.Aircraft.Requirements.CruiseMach;
H_g  = obj.Controller.getSetting('FuelHg') * 1000;

seaATM = Atmosphere(0);
Alt = obj.Aircraft.Requirements.Altitude;
ATM = Atmosphere(Alt);

relTemp = ATM.Temperature / seaATM.Temperature;           % Relative temperature
dH_e    = Alt + cruiseSpeed^2 / 2 / seaATM.Gravity;       % Change in energy height
 if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
       results = obj.Controller.getModuleResults('Class1Hybrid');
       LD = nanmean(results.HarmonicMission.hybridData.MA.cr.aero.LD);
 else
    LD = obj.Aircraft.PerformanceParameters.CruiseLD;
 end
Engines = obj.Aircraft.findPart('Engine');

if isfield(obj.Aircraft.PerformanceParameters,'SFC')
    cruiseSFC  = obj.Aircraft.PerformanceParameters.SFC;
elseif isfield(obj.Aircraft.PerformanceParameters,'BSFC')
    cruiseBSFC  = obj.Aircraft.PerformanceParameters.BSFC;
    CruisepropEff = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
end

switch Engines{1}.Type
    case {'ElectroProp','ElectroFan','BoostedTurboFan'}
        Range = obj.Aircraft.Requirements.Range/obj.Results.HarmonicMission.FFTotal*FFtotal*1000;
        MissionFF = 0.8*FFtotal;
        ResFF_TOM = 0.2*FFtotal;
        return
    case 'TurboFan' %torenbeek 2013 3.12
        OEF = 0.2816*cruiseMach/(cruiseSFC/sqrt(relTemp));
        lostRange = 0.8 * dH_e * LD;     % ESDU 74018
    case {'TurboProp','DuctedFan'}
        %torenbeek cp needs N/s/W for H_g in m
        OEF = CruisepropEff / ((cruiseBSFC/3600/1000/1000*seaATM.Gravity) * (H_g));
        lostRange = 0.4 * dH_e * LD;     % ESDU 77015  %change to 0.4 !!!!!!!1
end

rangePar = OEF * LD;

% Range factor compensates for the difference in accuracy between Class 2 method and Mission analysis method
if nargin == 2
    RangeFactor = 1;
    CalculateResFuel = true;
elseif nargin == 3
    CalculateResFuel = true;
elseif nargin > 3
    CalculateResFuel = false;
end

GuessRange = obj.Aircraft.Requirements.Range/obj.Results.HarmonicMission.FFTotal*FFtotal*1000;
GuessMissionFF = FFtotal-0.03;

RangeError = inf;
MissionFFerror = inf;
count = 0;
while RangeError > 0.001 && count < 50
    while MissionFFerror > 0.001
        
        if CalculateResFuel
            
            if isfield(obj.Aircraft.Requirements,'DivRange')
                divRange = obj.Aircraft.Requirements.DivRange * 1000;
            else
                divRange = 0;
            end
            if isfield(obj.Aircraft.Requirements,'ExtensionTime')
                ExtensionTime = obj.Aircraft.Requirements.ExtensionTime * 60;
            else
                ExtensionTime = 0;
            end
            if isfield(obj.Aircraft.Requirements, 'LoiterTime')
                LoiterTime = obj.Aircraft.Requirements.LoiterTime * 60;
            else
                LoiterTime = 0;
            end
            if isfield(obj.Aircraft.Requirements,'resFuelFrac')
                resFuelFrac = obj.Aircraft.Requirements.resFuelFrac;
            else
                resFuelFrac = 0;
            end
            resFFext   = ExtensionTime * cruiseSpeed / GuessRange;
            resFFdiv   = 1.2 * divRange / GuessRange;
            resFFltr   = 0.2 * (LoiterTime/3600) * H_g / GuessRange * (1 - GuessMissionFF);
            resFFfrac  = resFuelFrac;
            resFF_missionFuel      = resFFext + resFFdiv + resFFltr + resFFfrac;                                    % Wfres/Wf_mission
            MissionFF = FFtotal/(1+resFF_missionFuel);
            ResFF_TOM = resFF_missionFuel*MissionFF;
            
        else
            ResFuelMass = FFres*ZFM;
            MissionFF = (FFtotal*TOM-ResFuelMass)/TOM;
            ResFF_TOM = ResFuelMass/TOM;
        end
        
        MissionFFerror = abs((MissionFF-GuessMissionFF)/GuessMissionFF);
        GuessMissionFF = GuessMissionFF + (MissionFF-GuessMissionFF);
    end
    
    Range = ((MissionFF*H_g*rangePar)/(1-0.5*MissionFF) - lostRange) * RangeFactor;
    
    RangeError = abs((Range-GuessRange)/GuessRange);
    GuessRange = GuessRange + (Range-GuessRange);
    MissionFFerror = inf;
    count = count+1;
end
Range = Range/1000;

end

function PlotPlRange(obj,OEM,HarmResFuelMass,missionCount)

%% Payload range diagram
Class2PayloadRange = obj.Controller.getFigure(11);
set(Class2PayloadRange,'Name','Class 2 Payload-Range diagram')
cla
% harmonic mission
plot(obj.Aircraft.Requirements.Range,OEM/1e3,'ro')
hold on
plot(obj.Aircraft.Requirements.Range,(OEM+obj.Results.HarmonicMission.PLM)/1e3,'rs')
h1 = plot(obj.Aircraft.Requirements.Range,obj.Results.HarmonicMission.MTOM/1e3,'rx');
% ferry and kink mission
plot(obj.Results.KinkMission.Range,OEM/1e3,'co')
plot(obj.Results.KinkMission.Range,(OEM+obj.Results.KinkMission.PLM)/1e3,'cs')
h2 = plot(obj.Results.KinkMission.Range,obj.Results.KinkMission.TOM/1e3,'cx');

plot(obj.Results.FerryMission.Range,OEM/1e3,'go')
h3 = plot(obj.Results.FerryMission.Range,obj.Results.FerryMission.TOM/1e3,'gx');

OEMline(1,1) = 0;
OEMline(1,2) = OEM/1e3;
OEMline(2,1) = obj.Aircraft.Requirements.Range;
OEMline(2,2) = OEM/1e3;
OEMline(3,1) = obj.Results.KinkMission.Range;
OEMline(3,2) = OEM/1e3;
OEMline(4,1) = obj.Results.FerryMission.Range;
OEMline(4,2) = OEM/1e3;

PayloadLine(1,1) = 0;
PayloadLine(1,2) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
PayloadLine(2,1) = obj.Aircraft.Requirements.Range;
PayloadLine(2,2) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
PayloadLine(3,1) = obj.Results.KinkMission.Range;
PayloadLine(3,2) = (OEM+obj.Results.KinkMission.PLM)/1e3;
PayloadLine(4,1) = obj.Results.FerryMission.Range;
PayloadLine(4,2) = OEM/1e3;

ReserveLine(1,1) = 0;
ReserveLine(1,2) = (OEM+obj.Results.HarmonicMission.PLM+HarmResFuelMass)/1e3;
ReserveLine(2,1) = obj.Aircraft.Requirements.Range;
ReserveLine(2,2) = (OEM+obj.Results.HarmonicMission.PLM+HarmResFuelMass)/1e3;
ReserveLine(3,1) = obj.Results.KinkMission.Range;
ReserveLine(3,2) = (OEM+obj.Results.KinkMission.PLM+obj.Results.KinkMission.FMres)/1e3;
ReserveLine(4,1) = obj.Results.FerryMission.Range;
ReserveLine(4,2) = (OEM+obj.Results.FerryMission.FMres)/1e3;

TOMline(1,1) = 0;
TOMline(1,2) = (OEM+obj.Results.HarmonicMission.PLM+HarmResFuelMass)/1e3;
TOMline(2,1) = obj.Aircraft.Requirements.Range;
TOMline(2,2) = obj.Results.HarmonicMission.MTOM/1e3;
TOMline(3,1) = obj.Results.KinkMission.Range;
TOMline(3,2) = obj.Results.KinkMission.TOM/1e3;
TOMline(4,1) = obj.Results.FerryMission.Range;
TOMline(4,2) = obj.Results.FerryMission.TOM/1e3;


for i =1:missionCount
    if ~strcmp(obj.Aircraft.MissionRequirements.Mission{i}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
        plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,OEM/1e3,'bo');
        plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,(OEM+obj.Results.InputMissions{i}.PLM)/1e3,'bs');
        h4 = plot(obj.Aircraft.MissionRequirements.Mission{i}.Range,obj.Results.InputMissions{i}.TOM/1e3,'bx');
    end
end

h5 = plot(OEMline(:,1),OEMline(:,2),'k-.');
h6 = plot(PayloadLine(:,1),PayloadLine(:,2),'k--');
h7 = plot(ReserveLine(:,1),ReserveLine(:,2),'k:');
h8 = plot(TOMline(:,1),TOMline(:,2),'k-');
% yl = ylim;
% ylim([0 yl(2)]);
title('Class 2 Payload - Range')
xlabel('Range [km]')
ylabel('Aircraft mass [t]')

if ~strcmp(obj.Aircraft.MissionRequirements.Mission{i}.Name,obj.Aircraft.MissionRequirements.HarmSameInputMission)
    legend([h1 h2 h3 h4 h5 h6 h7 h8],{'Harmonic Mission','Max Fuel Mission','Ferry Mission','Input Missions','OEM','Payload','Reserve Fuel','TOM'},'Location','SouthWest')
else
    legend([h1 h2 h3 h5 h6 h7 h8],{'Harmonic Mission','Max Fuel Mission','Ferry Mission','OEM','Payload','Reserve Fuel','TOM'},'Location','SouthWest')
end

end

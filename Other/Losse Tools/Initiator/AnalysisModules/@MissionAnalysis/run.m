function run(obj)
% MissionAnalysis MODULE
% Developed by: Alexander Wortmann (2014)
% Modified by: M. Brown, JYB (2015/16)

% Custom mission scenario can be created by putting ModuleInput.Custom == 1

% If the module is run stand-alone, it will calculate a standard scenario
% where the fuel burn is determined

% Breakdown of mission segments can be found in mission.m

%% Calculate SFC for flight profile with Off-design Engine Simulation
Detail = obj.Controller.getSetting('MissionAnalysisDetail');
obj.number = 1;

if Detail == 2
    try
        Mcr = obj.Aircraft.Requirements.CruiseMach;
        Hcr = obj.Aircraft.Requirements.Altitude/1000;
        AllEngines = obj.Aircraft.findPart('Engine');
        BPR = AllEngines{1}.BypassRatio;
        TT4 = obj.Controller.getSetting('EngineTT4');
        
        % Create lower altitude SFC relation
        Altitudes = [0 0.5 1 1 0.5 0 ]*Hcr;
        Machs     = [0 0.5 0.5 1 1 0.5]*Mcr;
        SFCcl     = zeros(1,6);
        fprintf('Running engine model for: ')
        for i = 1:length(Altitudes)
            fprintf('H=%.2f km and M=%.2f.',Altitudes(i),Machs(i))
            SFCcl(i) = OFFD_simulation(Machs(i),Altitudes(i)*1000,Mcr,Hcr*1000,BPR,TT4);
            if i~=6; for j = 1:21+floor(log10(Altitudes(i)+10)-log10(20)+1); fprintf('\b'); end; end
        end
        fprintf('\n')
        [f,gof] = fit([Altitudes', Machs'],SFCcl', 'poly22');
        %plot(f, [Altitudes', Machs'], SFCcl');
        SFCf.climb = f; % Function inputs X = Altitude (in km), Y = Mach, Z = SFC
    catch
        warning('Off design engine model failed, using simple SFC')
        SFCf = 0;
        Detail = 1;
    end
else
    SFCf = 0;
end

%% MODIFICATIONS - Malcom Brown 10-2015
MissData = obj.Aircraft.MissionRequirements.Mission;
weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
SkipMission = obj.Aircraft.MissionRequirements.HarmSameInputMission;
OEM = weightResults.OEM;
Inputs.MTOM = weightResults.HarmonicMission.MTOM;

Inputs.engineResults = obj.Controller.getModuleResults('EngineModel');
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
   Inputs.WTloadingResults = obj.Controller.getModuleResults('Class1Hybrid');
   if ~isfield(Inputs.WTloadingResults,'WS') %hybrid config but not hybrid controller!
      Inputs.WTloadingResults = obj.Controller.getModuleResults('WingThrustLoading');      
   end
else
    Inputs.WTloadingResults = obj.Controller.getModuleResults('WingThrustLoading');
end
Inputs.CLmaxResults = obj.Controller.getModuleResults('CleanCLmax');

% Run the drag module for a variable CG such that the CG and thus trim drag
% is applied in the new drag polar
DragModuleInput.Detail = 'VariableCG';
obj.Controller.writeModuleInput('DragModule',DragModuleInput);
obj.Controller.resetModule('DragModule');
obj.Controller.runModule('DragModule');
Inputs.DragModuleHandle = obj.Controller.getModuleHandle('DragModule');
C2Handle = obj.Controller.getModuleHandle('Class2WeightEstimation');

% % Call AVL and create the induced drag polar with CG chift over flight envelope
% Inputs.CDindFit = RunAVLpolar(obj,weightResults);

mode = 'Range';
ExtendedMission = 1;

plotMasses = struct;

%% Run the harmonic mission first
obj.MissionName = 'Harmonic';
fprintf('Running %s mission...\n',obj.MissionName)
Range = obj.Aircraft.Requirements.Range;
Mach = obj.Aircraft.Requirements.CruiseMach;
Altitude = obj.Aircraft.Requirements.Altitude;
PM = obj.Aircraft.Requirements.PayloadMass;
ZFM = OEM + PM;
FM = weightResults.HarmonicMission.FM;
CGxyComp = weightResults.CGfly(1,2:3);
Inputs.FFMission = weightResults.HarmonicMission.FFMission;
Inputs.FFReserve = weightResults.HarmonicMission.FFReserve;
Inputs.Detail = Detail;
Inputs.SFCf = SFCf; % Function inputs X = Altitude (in km), Y = Mach, Z = SFC
Inputs.CGFuelFit = C2Handle.CGFuelFit.Harmonic;
Inputs.CGxyComp = CGxyComp;
Results.Harmonic = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission);

harmonicMasses.PLM = PM;
harmonicMasses.FM = FM;
harmonicMasses.ResFM = Inputs.FFReserve * ZFM;
harmonicMasses.ZFM = ZFM;
harmonicMasses.OEM = OEM;
plotMasses.Harmonic = harmonicMasses;

%% Run the rest of the input missions. If one is the same as harmonic mission it is skipped
for i = 1:length(MissData)
    if ~strcmpi(MissData{i}.Name,SkipMission)
        obj.number = 1 + i;
        obj.MissionName = MissData{i}.Name;
        fprintf('Running %s mission...\n',obj.MissionName)
        Range = MissData{i}.Range;
        Mach = MissData{i}.CruiseMach;
        Altitude = MissData{i}.Altitude;
        PM = MissData{i}.PayloadMass;
        ZFM = OEM + PM;
        FM = weightResults.InputMissions{i}.FM;
        %%% change CG fit to that for the individual mission once it has been inplemented in class 2
        Inputs.FFMission = weightResults.InputMissions{i}.FFMission;
        Inputs.FFReserve = weightResults.InputMissions{i}.FFReserve;
        Inputs.Detail = Detail;
        Inputs.SFCf = SFCf; % Function inputs X = Altitude (in km), Y = Mach, Z = SFC
        Inputs.CGFuelFit = C2Handle.CGFuelFit.InputMissions{i};
        Results.InputMissions{i} = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission);
        
        missionMasses.PLM = PM;
        missionMasses.FM = FM;
        missionMasses.ResFM = Inputs.FFReserve * ZFM;
        missionMasses.ZFM = ZFM;
        missionMasses.OEM = OEM;
        plotMasses.InputMissions{i} = missionMasses;
    else
        Results.InputMissions{i} = Results.Harmonic;
        plotMasses.InputMissions{i} = harmonicMasses;
    end
end

%% Max fuel mission
obj.MissionName = 'MaxFuel';
obj.number = obj.number + 1;
fprintf('Running %s mission...\n',obj.MissionName)
mode = 'Fuel';
Range = NaN;
Mach = obj.Aircraft.Requirements.CruiseMach;
Altitude = obj.Aircraft.Requirements.Altitude;
FM = weightResults.FerryMission.FM;
PLM = weightResults.HarmonicMission.MTOM - OEM - FM;
ZFM = OEM + PLM;
Inputs.FFReserve = weightResults.FerryMission.FFReserve;
reserveFuel = Inputs.FFReserve * ZFM;
Inputs.FFMission = (FM-reserveFuel)/weightResults.HarmonicMission.MTOM;
Inputs.Detail = Detail;
Inputs.SFCf = SFCf; % Function inputs X = Altitude (in km), Y = Mach, Z = SFC
Inputs.CGFuelFit = C2Handle.CGFuelFit.Ferry;
Results.MaxFuel = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission);

missionMasses.PLM = PLM;
missionMasses.FM = FM;
missionMasses.ResFM = Inputs.FFReserve * ZFM;
missionMasses.ZFM = ZFM;
missionMasses.OEM = OEM;
plotMasses.MaxFuel = missionMasses;

%% Ferry Mission
obj.MissionName = 'Ferry';
obj.number = obj.number + 1;
fprintf('Running %s mission...\n',obj.MissionName)
mode = 'Fuel';
Range = NaN;
Mach = obj.Aircraft.Requirements.CruiseMach;
Altitude = obj.Aircraft.Requirements.Altitude;
ZFM = OEM;
FM = weightResults.FerryMission.FM;
Inputs.FFMission = weightResults.FerryMission.FFMission;
Inputs.FFReserve = weightResults.FerryMission.FFReserve;
Inputs.Detail = Detail;
Inputs.SFCf = SFCf; % Function inputs X = Altitude (in km), Y = Mach, Z = SFC
Inputs.CGFuelFit = C2Handle.CGFuelFit.Ferry;
Results.Ferry = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission);

missionMasses.PLM = 0;
missionMasses.FM = FM;
missionMasses.ResFM = Inputs.FFReserve * ZFM;
missionMasses.ZFM = ZFM;
missionMasses.OEM = OEM;
plotMasses.Ferry = missionMasses;

obj.plotPayloadRange(plotMasses, Results);

obj.Results = Results;

run@AnalysisModule(obj)

end
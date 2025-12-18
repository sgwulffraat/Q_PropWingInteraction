function Out = CollectData(obj,a)

%Out.aircraft = a;

Class2 = obj.Controller.getModuleResults('Class2WeightEstimation');
Class2Handle = obj.Controller.getModuleHandle('Class2WeightEstimation');
% obj.Controller.getModuleResults(
% obj.Controller.getModuleResults(
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    hybrid = true;
    Class1 = obj.Controller.getModuleResults('Class1Hybrid');
else
    WPresult = obj.Controller.getModuleResults('WingThrustLoading');
    Class1 = obj.Controller.getModuleResults('Class1WeightEstimation');
    hybrid = false;
end

Engines = obj.Aircraft.findPart('Engine');
nonElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Turbine')),Engines));
ElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Electric')),Engines));

Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');
%% Gather Data
MTOM = Class2.HarmonicMission.MTOM;
WS = Class1.WS;
% try
%     Thrust = sum(cellfun(@(x) x.Thrust,Engines,'UniformOutput',false));
% catch
%     Thrust = 0;
% end
% try
%     TW = WPresult.TW;
% catch
%     TW = Thrust/(MTOM*9.80665);
% end

%this can be calculated and can be different based on inputmissions
HarmonicRange = obj.Aircraft.Requirements.Range;

if hybrid
    switch obj.Aircraft.ConfigurationParameters.HybridConfiguration
        case 'conventional'
            WP = Class1.ComponentWP.GT;
            PowerGT = sum(cellfun(@(x) x.Motor(1).Power,Engines));
%             Power = PowerGT;
            PowerEM = 0;
            PowerGen = 0;   
            WPgt = Class1.ComponentWP.GT;%get GTM
            WPgen = 0;
            WPem = 0;
%             WPgt = WP;
%             WPem = 0;
        case 'PTE'
            WP = Class1.ComponentWP.GT;
            WPgt = Class1.ComponentWP.GT;%get GTM
            WPgen = Class1.ComponentWP.EM1;
            WPem = Class1.ComponentWP.EM2;
            PowerGT = 0;            
            PowerEM = 0;
            PowerGen = 0;
            for e = 1:length(Engines)
                for m = 1:length(Engines{e}.Motor)
                    if strcmp(Engines{e}.Motor(m).Type,'Turbine')
                        PowerGT = PowerGT + Engines{e}.Motor(m).Power;
                    end
                    if strcmp(Engines{e}.Motor(m).Type,'Electric')
                        PowerEM = PowerEM + Engines{e}.Motor(m).Power;
                    end
                    if strcmp(Engines{e}.Motor(m).Type,'Generator')
                        PowerGen = PowerGen + Engines{e}.Motor(m).Power;
                    end         
                end
            end
            
        case 'parallel'
            WP = Class1.ComponentWP.GT;
            WPgt = Class1.ComponentWP.GT;%get GTM
            WPgen = Class1.ComponentWP.EM1;
            WPem = Class1.ComponentWP.EM2;
            PowerGT = 0;
            PowerEM = 0;
            PowerGen = 0;
            for e = 1:length(Engines)
                for m = 1:length(Engines{e}.Motor)
                    if strcmp(Engines{e}.Motor(m).Type,'Turbine')
                        PowerGT = PowerGT + Engines{e}.Motor(m).Power;
                    end
                    if strcmp(Engines{e}.Motor(m).Type,'Electric')
                        PowerEM = PowerEM + Engines{e}.Motor(m).Power;
                    end
                    if strcmp(Engines{e}.Motor(m).Type,'Generator')
                        PowerGen = PowerGen + Engines{e}.Motor(m).Power;
                    end                    
                end
            end
    end
else
    try
        WP = WPresult.WP;
%         PowerGT = Power;
        PowerEM = 0;
        WPgt = WP;
        WPem = 0;
    catch
        WP = 0;
        PowerGT = 0;
        PowerEM = 0;
        WPgt = 0;
        WPem = 0;
    end
end

OEM = Class2.OEM;
if hybrid
    TW = Class1.HEPDesign.TW_WSdes;

%     Class1.HEPDesign.inputs.m;
    AeroDes = Class1.HEPDesign.AEROdes.minWS;
%     Class1.HEPDesign.AC;    
    names = fieldnames(AeroDes);
    for idx = 1:length(names)
        field = names{idx};
        Out.(strcat(field,'_v')) = AeroDes.(field).v;
        Out.(strcat(field,'_M')) = AeroDes.(field).M;
        Out.(strcat(field,'_CL_iso')) = AeroDes.(field).CL_iso;
        Out.(strcat(field,'_CD_iso')) = AeroDes.(field).CD_iso;
        Out.(strcat(field,'_chi')) = AeroDes.(field).chi;
        Out.(strcat(field,'_Tc')) = AeroDes.(field).Tc;
        Out.(strcat(field,'_Tc_conv')) = AeroDes.(field).Tc_conv;
        Out.(strcat(field,'_dCL')) = AeroDes.(field).dCL;
        Out.(strcat(field,'_dCD0')) = AeroDes.(field).dCD0;
        Out.(strcat(field,'_dCDi')) = AeroDes.(field).dCDi;
        Out.(strcat(field,'_detap')) = AeroDes.(field).detap;
        Out.(strcat(field,'_etap1')) = AeroDes.(field).etap1;
        Out.(strcat(field,'_etap2')) = AeroDes.(field).etap2;
        Out.(strcat(field,'_etap1_iso')) = AeroDes.(field).etap1_iso;
        Out.(strcat(field,'_etap2_iso')) = AeroDes.(field).etap2_iso;
        Out.(strcat(field,'_dCL_TV')) = AeroDes.(field).dCL_TV;
        Out.(strcat(field,'_CL')) = AeroDes.(field).CL;
        Out.(strcat(field,'_CD')) = AeroDes.(field).CD;
        Out.(strcat(field,'_LD_iso')) = AeroDes.(field).LD_iso;
        Out.(strcat(field,'_LD')) = AeroDes.(field).LD;
    end        
    

    Out.(strcat('Harmonic_','MTOM')) = 	    Class1.HarmonicMission.MTOM;
    Out.(strcat('Harmonic_','PLM')) = 	    Class1.HarmonicMission.PLM;
    Out.(strcat('Harmonic_','FM')) = 	    Class1.HarmonicMission.FM;
    Out.(strcat('Harmonic_','ZFM')) = 	    Class1.HarmonicMission.ZFM;
    Out.(strcat('Harmonic_','DLM')) = 	    Class1.HarmonicMission.DLM;
    Out.(strcat('Harmonic_','MLM')) = 	    Class1.HarmonicMission.MLM;
    Out.(strcat('Harmonic_','MRM')) =     	    Class1.HarmonicMission.MRM;    
    Out.(strcat('Harmonic_','WfStart')) = 	    Class1.HarmonicMission.WfStart;
    Out.(strcat('Harmonic_','FFTotal')) =       Class1.HarmonicMission.FFTotal;        % Wf_total / W_to
    Out.(strcat('Harmonic_','FFMission')) =     Class1.HarmonicMission.FFMission;    % Wf_mission / W_to
    Out.(strcat('Harmonic_','FFReserve')) =     Class1.HarmonicMission.FFReserve;     % Wf_res / W_zeroFuel
    Out.(strcat('Harmonic_','FFbat')) = 	    Class1.HarmonicMission.FFbat;
    Out.(strcat('Harmonic_','FFfuel')) = 	    Class1.HarmonicMission.FFfuel;
    Out.(strcat('Harmonic_','MBat')) = 	    Class1.HarmonicMission.MBat;
    Out.(strcat('Harmonic_','MFuel')) = 	    Class1.HarmonicMission.MFuel;

    
    for idx = 1:length(Class1.InputMissions)
        MissionName = strcat(Class1.InputMissions{idx}.MissionName,'_');
        MissionName = regexprep(MissionName, '\s+', '');
        Out.(strcat(MissionName,'TOM')) = 	        Class1.InputMissions{idx}.TOM;
        Out.(strcat(MissionName,'PLM')) = 	        Class1.InputMissions{idx}.PLM;
        Out.(strcat(MissionName,'FM')) = 	        Class1.InputMissions{idx}.FM;
        Out.(strcat(MissionName,'ZFM')) = 	        Class1.InputMissions{idx}.ZFM;
        Out.(strcat(MissionName,'MRM')) =     	        Class1.InputMissions{idx}.MRM;    
        Out.(strcat(MissionName,'WfStart')) = 	        Class1.InputMissions{idx}.WfStart;
    	    
        Out.(strcat(MissionName,'FFTotal')) = 	        Class1.InputMissions{idx}.FFTotal;
        Out.(strcat(MissionName,'FFMission')) = 	        Class1.InputMissions{idx}.FFMission;
        Out.(strcat(MissionName,'FFReserve')) = 	        Class1.InputMissions{idx}.FFReserve;
        Out.(strcat(MissionName,'FFbat')) = 	        Class1.InputMissions{idx}.FFbat;
        Out.(strcat(MissionName,'FFfuel')) = 	        Class1.InputMissions{idx}.FFfuel;
        Out.(strcat(MissionName,'MBat')) = 	        Class1.InputMissions{idx}.MBat;
        Out.(strcat(MissionName,'MFuel')) =   	        Class1.InputMissions{idx}.MFuel;   
    end
%     cases =  fieldnames(Class1.HEPDesign.AEROdes.minWS);
%     for idx = 1:length(cases)
%         casename = cases{idx};
%         subcases = fieldnames(Class1.HEPDesign.AEROdes.minWS.(casename));
%         for jdx = 1:length(subcases)
%             subname = subcases{jdx};
%             Out.(strcat(casename,'_',subname)) = Class1.HEPDesign.AEROdes.minWS.(casename).(subname);
%         end
%     end
%     
%     
%     Energy = Class1.MissionI.Etot;
%     PSECcruise = Class1.MissionI.SECcruise;
%     TSFCcruise = Class1.MissionI.SFCcruise;
%     BM = Class2.HarmonicMission.MBat;
%     FM = Class2.HarmonicMission.MFuel;
else
%     FM = Class2.HarmonicMission.FM;
end

for i = 1:length(Engines)
    total = Class2Handle.sumStruct(Class2.Parts.(removeSpaces(Engines{i}.Name)));
    propMass(i) = total.Mass;
end
if~isempty(ElectEngines)
for i = 1:length(ElectEngines)
    total = Class2Handle.sumStruct(Class2.Parts.(removeSpaces(ElectEngines{i}.Name)));
    propMassElect(i) = total.Mass;
end
    eName = removeSpaces(ElectEngines{1}.Name);
    eMotorMass = Class2.Parts.(eName).DryEngineMass.Mass;
else
    propMassElect = 0;
    eMotorMass = 0;
end
for i = 1:length(nonElectEngines)
    total = Class2Handle.sumStruct(Class2.Parts.(removeSpaces(nonElectEngines{i}.Name)));
    engineMass(i) = total.Mass;
end
TotalEngineMass = sum(engineMass);
PropulsionMass = sum(propMass);
ElectPropMass = sum(propMassElect);
WingMass = Class2.Parts.MainWing.Mass;
FuselageMass = Class2.Parts.Fuselage.Mass;
LDmax = obj.Aircraft.PerformanceParameters.LDmax;

if isfield(Class2.Parts,'hybridElectWingCable')
    cableMass = Class2.Parts.hybridElectFuseCable.Mass + Class2.Parts.hybridElectWingCable.Mass;
else
    cableMass = 0;
end
eName = removeSpaces(nonElectEngines{1}.Name);
if isfield(Class2.Parts.(eName),'GeneratorMass')
    generatorMass = Class2.Parts.(eName).GeneratorMass.Mass;
else
    generatorMass = 0;
end
dryEngineMass = Class2.Parts.(eName).DryEngineMass.Mass;
h = figure(26); % 26
ax = gca;
ch = get(ax,'Children');
CD0 = str2num(strtok(ch(5).String{1}));
CD0misc = str2num(strtok(ch(7).String{1}));
CD0tot = CD0 + CD0misc;

%% Output order

Out.WS = WS;
Out.TW = TW.minWS.TO;
Out.Thrust = TW.minWS.TO*MTOM*9.80665/1000;
Out.WP = WP;
Out.PowerGT = PowerGT/1e3;
Out.PowerEM = PowerEM/1e3;
Out.PowerGen = PowerGen/1e3;
Out.MTOM = MTOM/1000;
Out.OEM = OEM/1000;
Out.HarmonicRange = HarmonicRange;
Out.PREE = (Class1.HarmonicMission.PLM*9.80665*HarmonicRange*1000)/(Class1.HarmonicMission.MFuel*9.80665*obj.Controller.getSetting('FuelHg')*1000+Class1.HarmonicMission.MBat*obj.Controller.getSetting('BatteryEnergyDensity')*3600);
Out.PropulsionSystemMass = PropulsionMass;
Out.ElectricPropulsionSystemMass = ElectPropMass + generatorMass*2;
Out.NonElectricPropulsionSystemMass = TotalEngineMass - generatorMass*2;
Out.GeneratorMass = generatorMass;
Out.DryEngineMass = dryEngineMass;
Out.EmotorMass = eMotorMass;
Out.NonElectricEngineMass = TotalEngineMass/length(nonElectEngines)-generatorMass;
Out.CableMass = cableMass;
Out.WingMass = WingMass;
Out.FuselageMass  =FuselageMass;
Out.LDmax = LDmax;
Out.CD0 = CD0tot;
if hybrid
    Out.WPgt = WPgt;
    Out.WPgen = WPgen;
    Out.WPem = WPem;    
end
Out.CGOEM = Class2.CGlimits.OEM;
Out.CGPayload = Class2.CGlimits.Payload;
Out.CGFuel = Class2.CGlimits.Fuel;
Out.FuselageLength = Fuselage.Length;
Out.FuselageDiameter = Fuselage.Diameter;
Out.WingArea = Wing.Area;
Out.WingSpan = Wing.Span;
Out.Sweep = Wing.SweepsLE(1);
Out.RootChord = Wing.RootChord;
Out.MainPropDiameter = nonElectEngines{1}.Fan.Diameter;
if ~isempty(ElectEngines)
	Out.ElectPropDiameter = ElectEngines{1}.Fan.Diameter;
else
	Out.ElectPropDiameter = NaN;
end
outFields = fieldnames(Out);
for idx = 1:length(outFields)
    fieldValue = Out.(outFields{idx});
    if isnan(fieldValue)
        fieldValue = 'nan';
        Out.(outFields{idx}) = fieldValue;
    elseif isinf(fieldValue)
        fieldValue = 'inf';
        Out.(outFields{idx}) = fieldValue;
    end       
end

function [s,WPdes] = estimateClass1Missions(obj,a,p,m,const,s,f,MA_in,class1WeightResults,WPdes,WSdes,AEROdes)
%main function for calling mission estimation N number of times, analyze
%results to determine whether harmonic has been covered. If not, add
%additional case and run again. This file replicates the structure and
%behaviour of the class 1 weight estimation for conventional aircraft.

% Initial guesses for convergence loop
MA_in.OEM = class1WeightResults.OEMexBat;       % Operative empty mass incl. powertrain and wing, excl. bat [kg] (module input respected in estimateClass1Weight)
missionCount = length(obj.Aircraft.MissionRequirements.Mission);

% Calculate the takeoff mass of the AC for each mission using the OEM and fuel fractions
for idx=1:missionCount
    %per mission!
    [M(idx),MA(idx),s,aircraft,WPdes] = obj.missionEstimationHybrid(idx,MA_in,a,p,m,const,s,f,WPdes,WSdes,AEROdes);
    
    MissionNames{idx,1} = removeSpaces(obj.Aircraft.MissionRequirements.Mission{idx}.Name);
    missionTOM(idx) = obj.MissRes.(MissionNames{idx,1}).TOM;
    missionZFM(idx) = obj.MissRes.(MissionNames{idx,1}).ZFM;
    missionFFtotal(idx)   = obj.MissRes.(MissionNames{idx,1}).FFTotal;
    missionDOHtotal(idx)  = obj.MissRes.(MissionNames{idx,1}).DOH_tot;
    missionFF_miss(idx)= obj.MissRes.(MissionNames{idx,1}).FFMission;
    missionResFF(idx) = obj.MissRes.(MissionNames{idx,1}).FFRes;
    missionResFF_miss(idx) = obj.MissRes.(MissionNames{idx,1}).resFF_missionFuel;
    missionFFbat(idx) = obj.MissRes.(MissionNames{idx,1}).FFbat;
    missionFFfuel(idx) = obj.MissRes.(MissionNames{idx,1}).FFfuel;
    missionDLM(idx) = obj.MissRes.(MissionNames{idx,1}).DLM;
    missionMLM(idx) = obj.MissRes.(MissionNames{idx,1}).MLM;
    missionPLM(idx) = obj.MissRes.(MissionNames{idx,1}).PLM;
    missionMRM(idx) = obj.MissRes.(MissionNames{idx,1}).MRM;
    missionWfStart(idx) = obj.MissRes.(MissionNames{idx,1}).WfStart;

end

% fuel mass for all the missions
missionFM  = missionTOM .* missionFFtotal;
OEM = MA_in.OEM;
maxPLM = class1WeightResults.maxPLM;
maxPLMindex = class1WeightResults.maxPLMindex;
% class1WeightResults.MaxCargoMass = max(allCargo);
%% Analyse the found mission TOM to determine the harmonic mission

% if there is only one mission it is automatically harmonic
if missionCount > 1  
    % Find maximum TOM from those calculated for each mission:
    [MTOM, MTOMindex] = max(missionTOM);

%     % use reserve fuel from MaxPL mission since it will have the lowest overall fuel fraction
%     ResFuelMass = missionResFF(maxPLMindex)*missionZFM(maxPLMindex);

    % TOM at max payload, use ZFM to account for batteries
%     TOM_MPL = missionZFM(maxPLMindex) / (1 - missionFFtotal(maxPLMindex));
     TOM_MPL = missionTOM(maxPLMindex);
     
  %%TODO  % Check that MTOM coincides with the TOM of the max payload mission
    if MTOM ~= TOM_MPL
        % if it does not it will size harmonic mission range since more fuel could be fitted at max payload
        obj.showMessage('Secondary mission critical, changing harmonic range')
        
        %use fsolve to find range, maxPLM; converge on MTOM
        MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');
        cruiseAlt = obj.Aircraft.MissionRequirements.Mission{MTOMindex}.Altitude;
        cruiseMach = obj.Aircraft.MissionRequirements.Mission{MTOMindex}.CruiseMach;
        startRange = obj.Aircraft.MissionRequirements.Mission{MTOMindex}.Range * 1000;
        
        %[MTOM,res]  = harmonicRangeFinder(maxPLM,Range,cruiseAlt,cruiseMach,missionFFtotal(MTOMindex),missionFF_miss(MTOMindex),missionDOHtotal(MTOMindex),MLMratio)
        a.Engines = obj.Aircraft.findPart('Engine');                                  % Call the engines
        % Correction for landing gear (0 if mounted under wing, -0.05 if not
        % mounted under wing
        if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
            if ~strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
                Klg = -0.05;
            else
                Klg = 0;
            end
        else
            Klg = -0.05;
        end    
        % Correction if composites are used
        if obj.Aircraft.ConfigurationParameters.CompositeStructures(2) ==1
            Kcomp = obj.Controller.getSetting('CompositeCorrection');
            Kcomp = Kcomp(2);
        else
            Kcomp = 1;
        end
        a.Klg = Klg;
        a.Kcomp = Kcomp;
        if isfield(obj.ModuleInput,'WeightResults')
            a.WeightResults = obj.ModuleInput.WeightResults;
        else
            a.WeightResults = [];
        end
        harmRangeConvergence = @(x) (MTOM - harmonicRangeFinder(maxPLM,x,cruiseAlt,cruiseMach,missionFFtotal(MTOMindex),missionFF_miss(MTOMindex),missionDOHtotal(MTOMindex),MLMratio,a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes));  % The parameterized function.
        
        [X,~,EXITFLAG] = fzero(@(x) harmRangeConvergence(x),startRange,optimset('TolX',1e3));

        if EXITFLAG ~=1
            error('Not converging, fix me!')
        end
        
        %compute outputs
        [~,res]  = harmonicRangeFinder(maxPLM,X,cruiseAlt,cruiseMach,missionFFtotal(MTOMindex),missionFF_miss(MTOMindex),missionDOHtotal(MTOMindex),MLMratio,a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes);
        obj.Results.HarmonicMission.hybridData.M = res.hybridData.M;
        obj.Results.HarmonicMission.hybridData.MA = res.hybridData.MA;
        s = res.hybridData.s;
        HarmRange = X;
        obj.Aircraft.MissionRequirements.HarmSameInputMission = 'none';      
        obj.Results.HarmonicMission.MTOM = res.TOM;
        obj.Results.HarmonicMission.PLM  = maxPLM;
        obj.Results.HarmonicMission.FM   = res.FM;
        obj.Results.HarmonicMission.ZFM  = res.ZFM;
        obj.Results.HarmonicMission.DLM  = res.DLM;
        obj.Results.HarmonicMission.MLM = res.MLM;
        obj.Results.HarmonicMission.MRM = res.MRM;
        obj.Results.HarmonicMission.WfStart = res.WfStart;
        obj.Results.HarmonicMission.FFTotal     = res.FFTotal;        % Wf_total / W_to
        obj.Results.HarmonicMission.FFMission   = res.FFMission;    % Wf_mission / W_to
        obj.Results.HarmonicMission.FFReserve   = res.FFReserve;     % Wf_res / W_zeroFuel
    
        obj.Results.HarmonicMission.FFbat = missionFFbat(maxPLMindex);
        obj.Results.HarmonicMission.FFfuel = missionFFfuel(maxPLMindex);
        obj.Results.HarmonicMission.MBat = missionFFbat(maxPLMindex)*MTOM;
        obj.Results.HarmonicMission.MFuel = missionFFfuel(maxPLMindex)*MTOM;    
        
    else
        obj.Results.HarmonicMission.hybridData.M = M(maxPLMindex);
        obj.Results.HarmonicMission.hybridData.MA = MA(maxPLMindex);
        % if it does, harmonic range is the same as that of the max payload mission
        HarmRange =  obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Range;
        obj.Aircraft.MissionRequirements.HarmSameInputMission = obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Name;
        % Write harmonic mission results
        obj.Results.HarmonicMission.MTOM = MTOM;
        obj.Results.HarmonicMission.PLM  = maxPLM;
        obj.Results.HarmonicMission.FM   = missionFM(maxPLMindex);
        obj.Results.HarmonicMission.ZFM  = missionZFM(maxPLMindex);
        obj.Results.HarmonicMission.DLM  = missionDLM(maxPLMindex);
        obj.Results.HarmonicMission.MLM = missionMLM(maxPLMindex);
        obj.Results.HarmonicMission.MRM = missionMRM(maxPLMindex);    
        obj.Results.HarmonicMission.WfStart = missionWfStart(maxPLMindex);
        obj.Results.HarmonicMission.FFTotal     = missionFFtotal(maxPLMindex);        % Wf_total / W_to
        obj.Results.HarmonicMission.FFMission   = missionFF_miss(maxPLMindex);    % Wf_mission / W_to
        obj.Results.HarmonicMission.FFReserve   = missionResFF(maxPLMindex);     % Wf_res / W_zeroFuel
    
        obj.Results.HarmonicMission.FFbat = missionFFbat(maxPLMindex);
        obj.Results.HarmonicMission.FFfuel = missionFFfuel(maxPLMindex);
        obj.Results.HarmonicMission.MBat = missionFFbat(maxPLMindex)*MTOM;
        obj.Results.HarmonicMission.MFuel = missionFFfuel(maxPLMindex)*MTOM;        
    end
    
    
%%done
    % Set Harmonic mission requirements
    obj.Aircraft.Requirements.Range = HarmRange;
    obj.Aircraft.Requirements.PayloadMass = maxPLM;
    
    missReq = obj.Aircraft.MissionRequirements.Mission{maxPLMindex};
    obj.Aircraft.Requirements.CargoMass = missReq.CargoMass;
    obj.Aircraft.Requirements.PaxMass = missReq.PaxMass;
    obj.Aircraft.Requirements.Pax = missReq.Pax;
    obj.Aircraft.Requirements.CruiseMach = missReq.CruiseMach;
    obj.Aircraft.Requirements.CruiseSpeed = missReq.CruiseSpeed;
    obj.Aircraft.Requirements.Altitude = missReq.Altitude;
    
    % Write input mission results
    for idx = 1:missionCount
        obj.Results.InputMissions{idx}.MissionName = obj.Aircraft.MissionRequirements.Mission{idx}.Name;
        obj.Results.InputMissions{idx}.TOM = missionTOM(idx);
        obj.Results.InputMissions{idx}.PLM  = missionPLM(idx);
        obj.Results.InputMissions{idx}.FM   = missionFM(idx);
        obj.Results.InputMissions{idx}.ZFM  = missionZFM(idx);
        obj.Results.InputMissions{idx}.MRM = missionMRM(idx);    
        obj.Results.InputMissions{idx}.WfStart = missionWfStart(idx);
        obj.Results.InputMissions{idx}.FFTotal = missionFFtotal(idx);
        obj.Results.InputMissions{idx}.FFMission = missionFF_miss(idx);
        obj.Results.InputMissions{idx}.FFReserve = missionResFF(idx);
        obj.Results.InputMissions{idx}.FFbat = missionFFbat(idx);
        obj.Results.InputMissions{idx}.FFfuel = missionFFfuel(idx);
        obj.Results.InputMissions{idx}.MBat = missionFFbat(idx)*missionTOM(idx);
        obj.Results.InputMissions{idx}.MFuel = missionFFfuel(idx)*missionTOM(idx);
    end
    
else
    % Only one mission so it is automatically harmonic
    if isfield(obj.Aircraft.Requirements,'MaxPaxInitial')
        MaxPaxInitial = obj.Aircraft.Requirements.MaxPaxInitial;
    else
        MaxPaxInitial = obj.Aircraft.MissionRequirements.Mission{1,1}.Pax;
    end
    obj.Aircraft.Requirements = obj.Aircraft.MissionRequirements.Mission{1,1};
    obj.Aircraft.Requirements.MaxPax = obj.Aircraft.MissionRequirements.Mission{1,1}.Pax;
    obj.Aircraft.Requirements.MaxPaxInitial = MaxPaxInitial;
    
    obj.Aircraft.MissionRequirements.HarmSameInputMission = obj.Aircraft.MissionRequirements.Mission{maxPLMindex}.Name;
  
    obj.Results.HarmonicMission.hybridData.M = M;
    obj.Results.HarmonicMission.hybridData.MA = MA;
    
    obj.Results.HarmonicMission.MTOM = missionTOM;
    obj.Results.HarmonicMission.PLM  = missionPLM;
    obj.Results.HarmonicMission.FM   = missionFM;
    obj.Results.HarmonicMission.ZFM  = missionZFM;
    obj.Results.HarmonicMission.DLM  = missionDLM;
    obj.Results.HarmonicMission.MLM = missionMLM;
    obj.Results.HarmonicMission.MRM = missionMRM;    
    obj.Results.HarmonicMission.WfStart = missionWfStart;
    obj.Results.HarmonicMission.FFTotal     = missionFFtotal;        % Wf_total / W_to
    obj.Results.HarmonicMission.FFMission   = missionFF_miss;    % Wf_mission / W_to
    obj.Results.HarmonicMission.FFReserve   = missionResFF;     % Wf_res / W_zeroFuel
    obj.Results.HarmonicMission.FFbat = missionFFbat;
    obj.Results.HarmonicMission.FFfuel = missionFFfuel;
    obj.Results.HarmonicMission.MBat = missionFFbat*missionTOM;
    obj.Results.HarmonicMission.MFuel = missionFFfuel*missionTOM;
    
    obj.Results.InputMissions{1}.MissionName = obj.Aircraft.MissionRequirements.Mission{1}.Name;
    obj.Results.InputMissions{1}.TOM = missionTOM;
    obj.Results.InputMissions{1}.PLM  = missionPLM;
    obj.Results.InputMissions{1}.FM   = missionFM;
    obj.Results.InputMissions{1}.ZFM  = missionZFM;
    obj.Results.InputMissions{1}.MRM = missionMRM;    
    obj.Results.InputMissions{1}.WfStart = missionWfStart;
    
    obj.Results.InputMissions{1}.FFTotal = missionFFtotal;
    obj.Results.InputMissions{1}.FFMission = missionFF_miss;
    obj.Results.InputMissions{1}.FFReserve = missionResFF;
    obj.Results.InputMissions{1}.FFbat = missionFFbat;
    obj.Results.InputMissions{1}.FFfuel = missionFFfuel;
    obj.Results.InputMissions{1}.MBat = missionFFbat*missionTOM;
    obj.Results.InputMissions{1}.MFuel = missionFFfuel*missionTOM;
    
    MTOM = missionTOM;
end

%% todo plotting class 1 payload range diagram

Class1PayloadRange = obj.Controller.getFigure(10);
set(Class1PayloadRange,'Name','Class 1 Payload-Range diagram')
clf
hold on
plot(obj.Aircraft.Requirements.Range,OEM/1e3,'ro')
plot(obj.Aircraft.Requirements.Range,(OEM+obj.Results.HarmonicMission.PLM)/1e3,'rs')
h1 = plot(obj.Aircraft.Requirements.Range,obj.Results.HarmonicMission.MTOM/1e3,'rx');
plotline(1,1) = 0;
plotline(1,2) = OEM/1e3;
plotline(1,3) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(1,4) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(2,1) = obj.Aircraft.Requirements.Range;
plotline(2,2) = OEM/1e3;
plotline(2,3) = (OEM+obj.Results.HarmonicMission.PLM)/1e3;
plotline(2,4) = obj.Results.HarmonicMission.MTOM/1e3;

for idx =1:missionCount
    plot(obj.Aircraft.MissionRequirements.Mission{idx}.Range,OEM/1e3,'bo');
    plot(obj.Aircraft.MissionRequirements.Mission{idx}.Range,(OEM+obj.Results.InputMissions{idx}.PLM)/1e3,'bs');
    h2 = plot(obj.Aircraft.MissionRequirements.Mission{idx}.Range,obj.Results.InputMissions{idx}.TOM/1e3,'bx');
    plotline(idx+2,1) = obj.Aircraft.MissionRequirements.Mission{idx}.Range;
    plotline(idx+2,2) = OEM/1e3;
    plotline(idx+2,3) = (OEM+obj.Results.InputMissions{idx}.PLM)/1e3;
    plotline(idx+2,4) = obj.Results.InputMissions{idx}.TOM/1e3;
end
plotline = sortrows(plotline);

h3 = plot(plotline(:,1),plotline(:,2),'k-.');
h4 = plot(plotline(:,1),plotline(:,3),'k--');
h5 = plot(plotline(:,1),plotline(:,4),'k-');
% yl = ylim;
% ylim([0 yl(2)]);
title('Class 1 Payload - Range')
xlabel('Range [km]')
ylabel('Aircraft mass [t]')
legend([h1 h2 h3 h4 h5],{'Harmonic Mission','Input Mission(s)','OEM','Payload','TOM'},'Location','Best')

obj.showMessage(['MTOM = ' num2str(round(MTOM/1e3,2)) 't OEM = ' num2str(round(OEM/1e3,2)) 't FF = '  num2str(obj.Results.HarmonicMission.FFTotal)]); 

% set the most current weight estimation method to Class 1 for calling weight results in other modules 
obj.Aircraft.WeightMethod = 'Class1Hybrid';


end
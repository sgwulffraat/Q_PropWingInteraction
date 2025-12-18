function run(obj)
%RUN Runs the EngineModel module

%% Calculate SFC if not provided as module input
if isfield(obj.ModuleInput,'SFC')
    obj.Results.CruiseSFC = obj.ModuleInput.SFC; %Set Cruise SFC equal to SFC
    obj.Results.LoiterSFC = obj.ModuleInput.SFC; %Set Loiter SFC equal to SFC

elseif isfield(obj.ModuleInput,'CruiseSFC') && isfield(obj.ModuleInput,'LoiterSFC')
    obj.Results.CruiseSFC = obj.ModuleInput.CruiseSFC;
    obj.Results.LoiterSFC = obj.ModuleInput.LoiterSFC;
    
else %Calculate SFC    
    weightResults = obj.Controller.getModuleResults('Class25WeightEstimation');
    
    if isempty(fieldnames(weightResults))
        weightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    end
    
    AllEngines = obj.Aircraft.findPart('Engine');
    N = length(AllEngines);
    ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
    
    performanceResults = obj.Controller.getModuleResults('PerformanceEstimation');
    
    % Required Thrust
    if isempty(fieldnames(performanceResults))
        DragHandle = obj.Controller.getModuleHandle('DragModule');
        if DragHandle.Completed    
            % if drag has been analytically determined use the drag polar
            
            % estimate mid cruise mass from mission fuel mass
            MTOM = weightResults.HarmonicMission.MTOM;
            MissionFM = weightResults.HarmonicMission.FFMission*MTOM;
            CruiseMass = sqrt(MTOM*(MTOM-MissionFM));
            
            Wing = obj.Aircraft.findPart('MainWing');
            
            CLcruise = (CruiseMass*ATM.Gravity)/(0.5*ATM.Density*obj.Aircraft.Requirements.CruiseSpeed^2*Wing.Area);

            CDcruise = DragHandle.DragPolarClean(CLcruise);
            
            FR = CDcruise*0.5*ATM.Density*obj.Aircraft.Requirements.CruiseSpeed^2*Wing.Area/1e3;
        else
            % No drag polar available yet so use empirical formula
            FR = (weightResults.HarmonicMission.MTOM*ATM.Gravity)/...
                (obj.Aircraft.PerformanceParameters.LDmax*(0.5*sqrt(3))*N) * 1e-3;
        end
    else
        FR = (weightResults.HarmonicMission.MTOM*ATM.Gravity)/(performanceResults.CruiseLD*N) * 1e-3;
    end
    
    Alt         = ATM.Altitude;                                 % Flight Altitude [m]
    Mach        = obj.Aircraft.Requirements.CruiseMach;         % Flight Speed [Mach]
    FPRC        = obj.Controller.getSetting('EngineFPRC');      % Settings Fan C PR
    FPRD        = obj.Controller.getSetting('EngineFPRD');      % Settings Fan Duct PR
    LPCPR       = obj.Controller.getSetting('EngineLPCPR');     % Settings LPC PR
    HPCPR       = obj.Controller.getSetting('EngineHPCPR');     % Setings HPC PR
    tt4         = obj.Controller.getSetting('EngineTT4');       % Settings Turbine Inlet Temperature T4
    CCPR        = obj.Controller.getSetting('EngineCCPR');      % Settings Combustion Chamber PR
    HPTStages   = obj.Controller.getSetting('EngineHPTStages'); % Settings Number of HPT stages
    LPTStages   = obj.Controller.getSetting('EngineLPTStages'); % Settings Number of LPT stages
    useMIME     = obj.Controller.getSetting('UseMIMEmodel');    % Settings use MIME model
	BPR         = AllEngines{1}.BypassRatio;                    % Input File - Bypass Ratio
    Type        = AllEngines{1}.Type;                           % Input File - Type of engine
    
    if strcmp(Type,'ElectroProp')
        for e=1:length(AllEngines)
            engineType = AllEngines{e}.Motor.Type;
            if strcmp(engineType,'Turbine')
                BPR = 0;
                Type = AllEngines{e}.Type;
            break
            end
        end
    end
    ok = false;
    switch Type
        
        %% Turbofan
        case {'TurboFan', 'TurboGen'}
        while ~ok
            % initial guess of the engine diameter
            D = AllEngines{1}.Diameter;
            
            % Iterate untill required thrust (FR) and design point engine thrust (F) are within a limit of 1e-2
            maxIter = 100;
            n = 0;
            F = 0;
            while abs(F-FR)/FR >= 1e-2 && n < maxIter
                % Choose to load turbofan or turboprop data
                if strcmp(Type,'TurboFan') && ~isempty(useMIME) && useMIME == true
%                     [F, mdotf, obj.MIME_model] = MIMEwrapper(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR, obj.MIME_model);
                    [F, mdotf, obj.MIME_model] = MIMEwrapper(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR, []);

                elseif strcmp(Type,'TurboFan')
                    [F,mdotf] = Turbofan_Initiator(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR,HPTStages,LPTStages);
                elseif strcmp(Type,'TurboProp') || strcmp(Type,'TurboGen')
%                     [~,a,~,rho]   = atmosisa(Alt);  % Load Atmospheric Data Dependent on Altitude
%                     CruiseVelocity = a * Mach;      % Cruise Velocity
                    
%                     % Switch between propeller models
%                     if strcmp(PropType,'ADT')
%                         % [T,PShaftR] = ADT(CruiseVelocity,FR,rho);
%                     elseif strcmp(PropType,'BEM')
%                         T = FR;                         % Temporary Fix
%                         PShaftR = FR * CruiseVelocity;  % Temporary Fix
%                         % [T,PShaftR] = BEM(CruiseVelocity,FR,rho);
%                     end
%                     ratio = T / PShaftR;
%force, not power!! kN
                    [F,mdotf] = Turboshaft_Initiator(D,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,HPTStages,LPTStages); %Design power and MFR
                    %F = P * ratio; %Force produced by turboprop
                end
                
                if ~isreal(F)
                    D = D*1.5;
                else
                    Di = D + sign(FR-F)*0.01;
                    
                    % Choose to load turbofan or turboprop data
                    if strcmp(Type,'TurboFan')&& ~isempty(useMIME) && useMIME == true
						Di = D + sign(FR-F)*0.1;
% 						[Fi, ~, ~] = MIMEwrapper(Di,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR, obj.MIME_model);
                        [Fi, ~, ~] = MIMEwrapper(Di,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR, []);

                    elseif strcmp(Type,'TurboFan')
                        Fi = Turbofan_Initiator(Di,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR,HPTStages,LPTStages);
                    elseif strcmp(Type,'TurboProp') || strcmp(Type,'TurboGen')
                        Fi = Turboshaft_Initiator(Di,Alt,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,HPTStages,LPTStages);
                    end
                    
                    dFdD = (Fi - F)/(Di - D);
                    D = D - ((F - FR)/dFdD);
                end
                n = n + 1;
            end
            
            if isreal(F)
                ok = true;
            else
                FPRC = 1 + (FPRC-1)/2;
                FPRD = 1 + (FPRD-1)/2;
                obj.showMessage(['Changing Fan pressure ratio to ' num2str(FPRC,3)]);
            end
            
        end
        
        if ~ok
            error('EngineModel did not converge to a feasible engine design');
        end
        
        if D >= 3.5
            obj.showMessage(['EngineModel limit reached, consider using more engines (diameter = ' num2str(D) ')']);
        end
        
%         SFC = (mdotf*ATM.Gravity*3.6)/F;
        SFC = obj.Aircraft.PerformanceParameters.SFC;
        
        obj.Results.CruiseSFC = SFC;
        obj.Results.LoiterSFC = 1.5*SFC;
        
        obj.Results.EngineDiameter = D;
        
        %% TurboProp and DuctedFan
        case {'TurboProp', 'DuctedFan'}
        
        Alt = ATM.Altitude;
        Mach = obj.Aircraft.Requirements.CruiseMach;
        [~,a] = atmosisa(Alt);
        V = Mach*a;
        [~,~,~,rho] = atmosisa(Alt);
        EAS = V * sqrt(rho/1.225);
        Psetting = obj.Controller.getSetting('DefaultCruisePowerSetting');
        Pmaxsetting = obj.Controller.getSetting('MaxContPowerSetting');
        Psetting = Psetting/Pmaxsetting;
        %[BSFC] = SFCProp(EAS,Alt,Psetting); %%Temporary engine fuelburn surface to be replaced with engine model
        BSFC = obj.Aircraft.PerformanceParameters.BSFC; %g/kwh
        obj.Results.CruiseBSFC = BSFC;
        obj.Results.LoiterBSFC = 1.5*BSFC;
        
%         obj.showMessage(['HARDCODED: SFC TurboProps']);
%         SFC = 0.513; %(mdotf*ATM.Gravity*3.6)/F; %%%hardcoded PM127 cruise SFC 0.477
        
        %-% Addition to use modern engine at high-power requests
        %   Data for TP400-D6 (Rolls Royce data sheet)
        %   As used on the A400M and the C-130 testbed
        %   Most powerful single-propeller turboprop motor
        %  Hardcoded SFC for the new regional aircraft with this engine
        if isequaln('RTP',obj.Controller.XMLFile(1:3)) || isequaln('DC9',obj.Controller.XMLFile(1:3))
            obj.showMessage('Engine SFC taken from XML for TP400-D6')
%             BSFC = obj.Aircraft.PerformanceParameters.BSFC;
        end
        
%         obj.Results.CruiseSFC = SFC;
%         obj.Results.LoiterSFC = SFC;
        
    end
        
    end


% obj.Aircraft.PerformanceParameters.SFC = obj.Results.CruiseSFC;

run@AnalysisModule(obj);

end


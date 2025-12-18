function run(obj)
%% Lift coefficients for drag polar

Engines = obj.Aircraft.findPart('Engine',true);
HTailPart = obj.Aircraft.findPart('HorizontalTail');
VTailParts = obj.Aircraft.findPart('VerticalTail',true);
        
        
% The distribution is fine around CL=0.2, starts expanding at CL=0.4 and is
% coarse at CL>1. This is achieved with cosine scaling to the third power.
PP = obj.Aircraft.PerformanceParameters;
maxCL = max([PP.CLmaxClean,PP.CLmaxLanding,PP.CLmaxTakeOff]);
distr = cumtrapz((1-cos(linspace(0,pi/2,obj.ModuleInput.PolarPoints))).^3+0.1)';
CL = maxCL*distr/distr(end)+obj.ModuleInput.minCL;

MI.CLs = CL;
obj.CL = CL;
obj.Results.CL = CL;

%% Get non-induced drag components
% Zero-lift drag
if strcmpi(obj.Controller.getSetting('DragMethod'),'Parasite')
    obj.Controller.writeModuleInput('ParasiteDragEstimation',MI);
    obj.Controller.runModule('ParasiteDragEstimation');
    ParasiteDragResult = obj.Controller.getModuleResults('ParasiteDragEstimation');
    CD0 = ParasiteDragResult.TotalCD;
    CD0_Misc = ParasiteDragResult.CD0Misc;
elseif strcmpi(obj.Controller.getSetting('DragMethod'),'Empirical')
    obj.Controller.writeModuleInput('EmpiricalDragEstimation',MI);
    obj.Controller.runModule('EmpiricalDragEstimation');
    EmpiricalDragResults = obj.Controller.getModuleResults('EmpiricalDragEstimation');
    CD0 = (EmpiricalDragResults.Contributions.CDp_sum + ...
           EmpiricalDragResults.Contributions.Interference + ...
           EmpiricalDragResults.Contributions.PSE);
    CD0_Misc = 0;
end

%% Get hardcoded setting values for flap and landing gear drag increments
eIncrementLandingFlaps = obj.Controller.getSetting('SpanEfficiencyIncrement_LandingFlaps');
eIncrementTakeOffFlaps = obj.Controller.getSetting('SpanEfficiencyIncrement_TakeOffFlaps');
CD0incrementLandingGear  = obj.Controller.getSetting('CD0increment_LandingGear');
CD0incrementLandingFlaps = obj.Controller.getSetting('CD0increment_LandingFlaps');
CD0incrementTakeOffFlaps = obj.Controller.getSetting('CD0increment_TakeOffFlaps');
CD0incrementCompressibility = obj.Controller.getSetting('CD0increment_Compressibility');

%% Get wave drag component
useWaveDrag = obj.Controller.getSetting('UseAnalyticalWaveDrag');
if ~isnan(useWaveDrag) && useWaveDrag
    CDw = CD0incrementCompressibility;
else
	obj.Controller.runModule('WaveDragEstimation');
	WaveDragResult = obj.Controller.getModuleResults('WaveDragEstimation');
	if isfield(WaveDragResult, 'TCDw_cruise') && ~isnan(WaveDragResult.TCDw_cruise)
		CDw = WaveDragResult.TCDw_cruise;
	else
		CDw = CD0incrementCompressibility;
	end
end

%% Create Polar
switch obj.ModuleInput.Detail
    case 'FixedCG'
        % changes in drag polar with CG (trim drag) not included
        % not yet needed and saves run time
        
        % AeroModule = obj.Controller.getModuleHandle('AVLAero');
        % polar = AeroModule.getTrimmedPolar(obj.Aircraft.Requirements.CruiseMach, 0:12);
        
        % CLind = polar.CL;
        % CDind = polar.CD;
		
		AVLResult = obj.Controller.getModuleResults('AVLVLM');
        
        CDind(1) = AVLResult.DesignCruise.CLlow.CD;
        CDind(2) = AVLResult.DesignCruise.Cruise.CD;
        CDind(3) = AVLResult.DesignCruise.CLHigh.CD;
        
        CLind(1) = AVLResult.DesignCruise.CLlow.CL;
        CLind(2) = AVLResult.DesignCruise.Cruise.CL;
        CLind(3) = AVLResult.DesignCruise.CLHigh.CL;
        
        % form induced drag polar with quadratic fit
        F_ind = fit(CLind',CDind','poly2');        
        
        
        %% Drag Polar clean
        % Combine drag components into total drag
        CD = CD0 + CDw + F_ind(CL);
        
%         %% Included DUUC effects on CDi in AVL
        
        %% Add Drag Results to Struct
        obj.CDclean = CD;
        obj.Results.CL = CL;
        obj.Results.CDclean = CD;
        
        %% Drag polar with flaps and landing gear extended
        
        kFit = fit((CLind.^2)',CDind','poly1');
        kCruise = kFit.p1;
        eCruise = 1/(pi*obj.Aircraft.ConfigurationParameters.WingAspectRatio*kCruise);
        
        CD0TakeOff = CD0 + CD0incrementTakeOffFlaps + CD0incrementLandingGear;
        CD0Landing = CD0 + CD0incrementLandingFlaps + CD0incrementLandingGear;
        %MH: Oswald factor for drag polar, e should be higher for flap
        %extension, because aircraft will be at lower angle of attack to
        %generate the same CL, hence the induced drag of the aircraft will
        %be less for the same lift coefficient. Hence and e-increment!
        %Doubts? => Ask Roelof or check Obert/Roskam
        eTakeOff = eCruise + eIncrementTakeOffFlaps;
        eLanding = eCruise + eIncrementLandingFlaps;
        
        obj.eCruise = eCruise;
        obj.eTakeOff = eTakeOff;
        obj.eLanding = eLanding;
        obj.Results.eCruise = eCruise;
        obj.Results.eTakeOff = eTakeOff;
        obj.Results.eLanding = eLanding;
        
        CDindTakeoff = CLind.^2/(pi*obj.Aircraft.ConfigurationParameters.WingAspectRatio*eTakeOff);
        CDindLanding = CLind.^2/(pi*obj.Aircraft.ConfigurationParameters.WingAspectRatio*eLanding);
        
        % form induced drag polar with quadratic fit
        F_indTO = fit(CLind',CDindTakeoff','poly2');
        F_indL = fit(CLind',CDindLanding','poly2');
        CDtakeoff = CD0TakeOff + CDw + F_indTO(CL);
        CDlanding = CD0Landing + CDw + F_indL(CL);
        
        obj.CDtakeoff = CDtakeoff;
        obj.CDlanding = CDlanding;
        obj.Results.CDtakeoff = CDtakeoff;
        obj.Results.CDlanding = CDlanding;
        obj.Results.CD0TakeOff = CD0TakeOff;
        obj.Results.CD0Landing = CD0Landing;

        % point where drag is minimum (used in WingThrustLoading)
        [CDmin,idmin] = min(CD);
        CLmin = CL(idmin);
        obj.CDmin = CDmin;
        obj.CLmin = CLmin;
        
        % max lift to drag ratio
        [LDmax,idmax] = max(CL./CD);
        CL_LDmax = CL(idmax);
        CD_LDmax = CD(idmax);
        obj.LDmax = LDmax;
        obj.CL_LDmax = CL_LDmax;
        obj.CD_LDmax = CD_LDmax;

        %% Plotting of drag polar
        
        % Feasible values per configuration
        CLs = CL(CL<=PP.CLmaxClean);
        CLsTO = CL(CL<=PP.CLmaxTakeOff);
        CLsL = CL(CL<=PP.CLmaxLanding);
        
        h = obj.Controller.getFigure(21);
        set(h,'Name','Drag Polar');
        clf
        title('Drag polar')
        hold on
        plot(obj.DragPolarClean(CLs),CLs,'linewidth',1.5)
        plot(obj.DragPolarTakeoff(CLsTO),CLsTO,'linewidth',1.5)
        plot(obj.DragPolarLanding(CLsL),CLsL,'linewidth',1.5)
        plot(obj.DragPolarClean(CLind),CLind,'o') % AVL points
        plot(CDmin,CLmin,'ks')
        plot(CD_LDmax,CL_LDmax,'go','linewidth',2)
        legend('C_D clean','C_D takeoff','C_D landing','Analysis data','C_D min','L/D max','location','best')
        plot([0,CD_LDmax*1.5],[0,CL_LDmax'*1.5],'g--')
        plot(get(gca,'XLim'),[0 0],'k-')
        hold off
        grid on
        xlabel('C_D')
        ylabel('C_L')
        
        p = obj.Controller.getFigure(26);
        set(p,'Name','Drag Breakdown');
        clf
        CD0cruise = interp1(CL,CD0,CLind(2));
        CD0_MiscCruise = interp1(CL,CD0_Misc,CLind(2));
        CDindCruise = CDind(2);
        x = [CD0cruise-CD0_MiscCruise, CD0_MiscCruise, CDw, CDindCruise];
        labels = {' CD0',' CD0 Misc',' CDw',' CDind'};
        text = strcat(arrayfun(@(y) num2str(round(y.*1e4,1)),x, 'UniformOutput',false)',labels');
        scale = 2/sum(x);
        q = pie(x.*scale);
        qText = findobj(q,'Type','text'); 
        for t = 1:length(qText)
           qText(t).String = text(t);
        end
        title(strcat('CD Cruise = ',num2str(round(sum(x)*1e4)),' cts'))
                
        %% Write results of module
        
        obj.Results.CDw = CDw;
        obj.Results.CD0 = interp1(CL,CD0,0);
        obj.Results.kCruise = kCruise;
        obj.Results.eCruise = eCruise;
        
        obj.Results.CL = CL;
        obj.Results.CLmin = CLmin;
        obj.Results.CDmin = CDmin;
        obj.Results.LDmax = LDmax;
        obj.Results.CL_LDmax = CL_LDmax;
        obj.Results.CD_LDmax = CD_LDmax;
        
        obj.showMessage(sprintf('CD0 = %.2f cts. clean Oswald cruise = %.4f.',interp1(CL,CD0,0)*10000,eCruise));

        
    case 'VariableCG'
        
       
        CruiseMach = obj.Aircraft.Requirements.CruiseMach;
        CruiseAltitude = obj.Aircraft.Requirements.Altitude;
        
        weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
        
        %% Run AVL for various CG and CL to get induced drag
        noCGrun = 2;
		noCLrun = 3;
        % Total CG shift in flight envelope
        CGshift = weightResults.CGfly;
        CGrun = linspace(0,1,noCGrun)'*(CGshift(2,:)-CGshift(1,:))+repmat(CGshift(1,:),noCGrun,1);
        obj.CG = CGrun(:,1)';
        obj.Results.CG = CGrun(:,1);

        % AeroModule = obj.Controller.getModuleHandle('AVLAero');
        % AeroResults = obj.Controller.getModuleResults('AVLAero');
        
        % Atm = Atmosphere(obj.Aircraft.Requirements.Altitude);
        % dynamicPressure = 0.5*Atm.Density*(AeroResults.MTOMCruise.Mach*Atm.SpeedOfSound)^2;
        % Sref = obj.Aircraft.Reference.Area;
        % Cref = obj.Aircraft.Reference.Chord;
        
		% CL range for clean flight envelope
        CLmin = 0;
        CLmax = 0.9*obj.Controller.getModuleResults('CleanCLmax').CLmax;
%         CLmax = 0.9*obj.Aircraft.PerformanceParameters.CLmaxClean;
        CLrun = linspace(CLmin,CLmax,noCLrun);
        
        % Mach range for the clean flight envelope
        
        % allow custom run of AVL and save the design cruise results
        AVLVLMinput.OffDesignCruise = 1;
        AVLVLMinput.SavePrevResults = 1;
        
        % Run avl for the mach ranges as multiple mach numbers not yet implemented in AVLVLM module
        AVLVLMinput.Mach = CruiseMach;
        AVLVLMinput.Altitude = CruiseAltitude;
        AVLRunName = strcat('Mach',strrep(num2str(CruiseMach),'.',''),'RunMode','CG');
        AVLVLMinput.RunMode = 'CG';
        AVLVLMinput.CG = CGrun;
        AVLVLMinput.CL = CLrun;
        AVLVLMinput.Trimmed = true;
        % AVLVLMinput.WeightMethod = WeightMethod;
        obj.Controller.removeModuleInput('AVLVLM');
        obj.Controller.resetModule('AVLVLM');
        obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
        obj.Controller.runModule('AVLVLM');
        obj.Controller.removeModuleInput('AVLVLM');
        clear AVLResults
        % Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
        AVLResults = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);
        
		
        % polar = Inputs.aeroResults.Polar.trimmed;
        
		% deltaXCG = CGrun(:,1) - AeroResults.MTOMCruise.Xref;
		% deltaCm = (weightResults.HarmonicMission.MTOM * deltaXCG) / ...
			% (dynamicPressure*Sref*Cref);
            
        for i_cg = 1:noCGrun
            % Drag polar clean per CG
            % polar = AeroModule.getTrimmedPolar(AeroResults.MTOMCruise.Mach, 0:12, deltaCm(i_cg));
            
            % CD(i_cg,:) = CD0 + CDw + interp1(polar.CL, polar.CD, CL);
            % kFit = fit((polar.CL.^2)',polar.CD','poly1');
			% k_i = kFit.p1;
			
			CDind = zeros(noCLrun,1);
            for i_cl = 1:noCLrun
                CDind(i_cl) = AVLResults.(['CG' num2str(i_cg)])(i_cl).CD;
            end
            
            % Drag polar clean per CG
            F_ind = fit(CLrun',CDind,'poly2');
            CD(i_cg,:) = CD0 + CDw + F_ind(CL);          
			k_i(i_cg) = F_ind.p1;
			eCruise(i_cg) = 1/(pi*obj.Aircraft.ConfigurationParameters.WingAspectRatio*k_i(i_cg));
        end
        
        kCruise = min(k_i);

%         %% Included DUUC effects on CDi in AVL
       
       
        %% Add Drag Results to Struct     
        obj.Results.CDw = CDw;
        obj.Results.CD0 = interp1(CL,CD0,0);
        obj.Results.kCruise = kCruise;
        obj.CDcleanCG = CD;
        obj.Results.CL = CL;
        obj.Results.CDcleanCG = CD;
        obj.Results.eCruise = eCruise;
        
        % Add non-CG shifted case to the results         
        obj.Results.CLmin = obj.CLmin;
        obj.Results.CDmin = obj.CDmin;
        obj.Results.LDmax = obj.LDmax;
        obj.Results.CL_LDmax = obj.CL_LDmax;
        obj.Results.CD_LDmax = obj.CD_LDmax;
        obj.showMessage(sprintf('CD0 = %.2f cts. mean Oswald cruise = %.4f.',interp1(CL,CD0,0)*10000,mean(eCruise)));

end

run@AnalysisModule(obj);
end

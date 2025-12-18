% Module performs a very simple analysis of effects of high-lift devices on wing lift (to be included in horizontal stability estimation; lift curve/ pitching moment)
% No sizing is performed, all high-lift devices are analysed and return
% Results contains the least complex that fits on the wing; others are stored for reference
% NB Torenbeek wing weight in Class 2 already accounts for the presence of HLD'simple

% Both LE and TE devices are computed

function run(self)
        
    if strcmpi(self.Aircraft.Type,'Prandtl')
        run@AnalysisModule(self);       
        return;
    end

    if ~isnan(self.Controller.getSetting('HasFlaps'))
        flaps = self.Controller.getSetting('HasFlaps');
    else
        flaps = false;
    end
    
    if ~isnan(self.Controller.getSetting('HasSlats'))
        slats = self.Controller.getSetting('HasSlats');
    else
        slats = false;
    end
    
    ModuleAssumptions.CLsafetymargin = 0.1;
    
	ModuleAssumptions.DeltaAlpha0Lift_Airfoil_TO = -10;
	ModuleAssumptions.DeltaAlpha0Lift_Airfoil_L = -15;
    
	ModuleAssumptions.Effectiveness_TO = 0.7;
	ModuleAssumptions.Effectiveness_L = 1.0;
    
	ModuleAssumptions.AileronSpanFraction = 0.2;
	ModuleAssumptions.LEcleanSpanFraction = 0.15;
    
	ModuleAssumptions.PlainFlap.Deflection_TO = 20; %aircraft settings?; angle 0 means not present?
	ModuleAssumptions.PlainFlap.Deflection_L = 60;
    
	ModuleAssumptions.SlottedFlap.Deflection_TO = 20;
	ModuleAssumptions.SlottedFlap.Deflection_L = 40;
    
	ModuleAssumptions.FowlerFlap.Deflection_TO = 20; 
	ModuleAssumptions.FowlerFlap.Deflection_L = 40;
    
	ModuleAssumptions.DoubleSlottedFlap.Deflection_TO = 20;
	ModuleAssumptions.DoubleSlottedFlap.Deflection_L = 59.6; %max of plot app g torenbeek
    
	ModuleAssumptions.TripleSlottedFlap.Deflection_TO = 20;
	ModuleAssumptions.TripleSlottedFlap.Deflection_L = 59.6;
	
    %same values for slats as for flaps? => slat would depend on flap..
    %slats in combination with double slotted and triple slotted only =>
    %otherwise easier to have more complex TE device
    ModuleAssumptions.Slat.Deflection_TO = 20;
	ModuleAssumptions.Slat.Deflection_L = 50;

    sparPositions = self.Controller.getSetting('SparPositions');
    inputs.cf_c_LE = sparPositions(1);
    inputs.cf_c_TE = sparPositions(2);

    
    %if no TE => add 0.1 delta as safety
    inputs.DeltaCLmaxTE.Land  = self.Aircraft.PerformanceParameters.CLmaxLanding - self.Aircraft.PerformanceParameters.CLmaxClean + ModuleAssumptions.CLsafetymargin*~slats;   %full required by TE devices
    inputs.DeltaCLmaxTE.Takeoff = self.Aircraft.PerformanceParameters.CLmaxTakeOff - self.Aircraft.PerformanceParameters.CLmaxClean + ModuleAssumptions.CLsafetymargin*~slats;    %full required by TE devices

    inputs.DeltaCLmaxLE.Land = ModuleAssumptions.CLsafetymargin*slats; %safety margin on LE, only when present
    inputs.DeltaCLmaxLE.Takeoff  = ModuleAssumptions.CLsafetymargin*slats; %safety margin on LE, only when present

    
    %other inputs, dependency on geometry and class 2
    Fuselage = self.Aircraft.findPart('Fuselage');
    Wing = self.Aircraft.findPart('MainWing');
    EqWing = Wing.equivalentWing;    
    AR = self.Aircraft.ConfigurationParameters.WingAspectRatio;
    WingArea = Wing.Area;

    Class2WeightResults = self.Controller.getModuleResults('Class2WeightEstimation');

    if isfield(self.Aircraft.Requirements, 'ApproachSpeed') && isfield(self.Aircraft.Requirements, 'LandingDistance')
        Vapproach1 = self.Aircraft.Requirements.ApproachSpeed;
        LandingDistance_feet = m2ft(self.Aircraft.Requirements.LandingDistance);
        Vapproach2 = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
        %critical
        Vapproach = min([Vapproach1, Vapproach2]);
    elseif isfield(self.Aircraft.Requirements, 'ApproachSpeed')
        Vapproach = self.Aircraft.Requirements.ApproachSpeed;
    elseif isfield(self.Aircraft.Requirements, 'LandingDistance')
        % Methods used in this function are from Roskam (p1, Ch.3)
        LandingDistance_feet = m2ft(self.Aircraft.Requirements.LandingDistance);
        Vapproach = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
    else
        error('No approach speed or landing distance requirement');
    end
    
    SeaLevelAtmosphere = Atmosphere(0);

    % used 1.23 as opposed to the usual 1.3 (Roskam part 1) on request of R. Vos since design id for 1g stall conditions
    VS.Landing = Vapproach / 1.23;
    VS.Takeoff = sqrt((Class2WeightResults.HarmonicMission.MTOM*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(self.Aircraft.PerformanceParameters.CLmaxTakeOff)));    
    
    SeaLevelAtmosphere = Atmosphere(0);                                    
    Mach.Landing = VS.Landing/SeaLevelAtmosphere.SpeedOfSound;
    Mach.Takeoff = VS.Takeoff/SeaLevelAtmosphere.SpeedOfSound;

    %prandtl-glauert correction
    Beta.Wing.Landing = sqrt(1-Mach.Landing^2);
    Beta.Wing.Takeoff = sqrt(1-Mach.Takeoff^2);
    
    %eta depends on airfoil lift curve slope and prandtl-glauert correction
    %** If the airfoil lift-curve slope as function of Mach is not known from experimental data, just approximate ? with 0.97
    %Cla = airfoil lift curve slope of the airfoil of the main wing
    Eta.Wing.Landing = 0.97;%Cla.Wing/(2*pi/Beta.Wing.Landing);
    Eta.Wing.Takeoff = 0.97;%Cla.Wing/(2*pi/Beta.Wing.Takeoff);
    
    inputs.CLalpha_clean.Land = (2*pi*AR)/(2+sqrt(4+(AR*Beta.Wing.Landing/Eta.Wing.Landing)^2*(1+((tand(EqWing.Sweep(0.5))^2)/(Beta.Wing.Landing^2)))));
    inputs.CLalpha_clean.Takeoff = (2*pi*AR)/(2+sqrt(4+(AR*Beta.Wing.Takeoff/Eta.Wing.Takeoff)^2*(1+((tand(EqWing.Sweep(0.5))^2)/(Beta.Wing.Takeoff^2)))));


    %analyze all devices and sort
    allTEdevices = self.analyzeTE(inputs,ModuleAssumptions, EqWing);
    allLEdevices = self.analyzeLE(inputs,ModuleAssumptions, EqWing);

    if ~flaps
        TE = [];
    else %for equivalent wing
        Swf_Smax_TE = 1 - ModuleAssumptions.AileronSpanFraction - max(Fuselage.Cabins{1}.FloorWidth)/EqWing.Span;
        TE = self.simplestHLD(allTEdevices,Swf_Smax_TE);%choose simplest
        Output.maxAllowedFlappedArea.TE = Swf_Smax_TE;
    end

    if ~slats
        LE = [];
    else %for equivalent wing
        Swf_Smax_LE = 1 - ModuleAssumptions.LEcleanSpanFraction - max(Fuselage.Cabins{1}.FloorWidth)/EqWing.Span;
        LE = self.simplestHLD(allLEdevices,Swf_Smax_LE);%choose simplest
        Output.maxAllowedFlappedArea.LE = Swf_Smax_LE;
    end

    Output.LE = LE;
    Output.TE = TE;
    
    if ~isempty(TE)
        if flaps && slats && ~isempty(LE)
            Output.CLalpha.Land = LE.Sprime_S.Land*TE.Sprime_S.Land*inputs.CLalpha_clean.Land;
            Output.CLalpha.Takeoff = LE.Sprime_S.Takeoff*TE.Sprime_S.Takeoff*inputs.CLalpha_clean.Takeoff;
        elseif flaps
            Output.CLalpha = TE.CLalpha_flapped;
        else
            Output.CLalpha=inputs.CLalpha_clean;
        end
    end

    Output.allTEdevices = allTEdevices;
    Output.allLEdevices = allLEdevices;
    Output.ModuleAssumptions = ModuleAssumptions;
    Output.inputs = inputs;
    self.Results = Output;

    run@AnalysisModule(self);
end
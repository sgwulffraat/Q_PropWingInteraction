function run(obj)
%RUN Run method of the EMWETWeight module

%% Main wing weight estimation

in.moduleInput = obj.ModuleInput;

if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput,'WeightResults')
    in.weightResults = obj.ModuleInput.WeightResults;
else
    in.weightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    in.weightResults.Total = in.weightResults.HarmonicMission;
end

WingPart = obj.Aircraft.findPart('MainWing',true);
in.Engines = obj.Aircraft.findPart('Engine',true);

PropulsionGroup = GeometryEstimation.sumMassesCG(in.weightResults.Parts.(removeSpaces(in.Engines{1}.Name)));
in.engineMass = PropulsionGroup.Mass;

    %Case emwet -> 2.5g pull up at Mmo/Vmo and the respective altitude!;
    %whichever is more critical
    %e.g. for A320 (from fligh sim data
    %http://www.satavirtual.org/fleet/A320LIMITATIONS.PDF)
    %       SL - 25,000     25,000 - 39000 
    %Vmo/Mmo    350             .82 
       
    %from quick calculation for A320, critical case would be Vmo @  25000ft for A320
    % which is roughly equivalent to Mcr + 0.04 @ Hcruise + 3000ft
    %For many aircraft Mmo ~= 0.04+Mcr; @~hcr+3000ft

%ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
ATMcrit = Atmosphere(obj.Aircraft.Requirements.Altitude+ft2m(3000));
%in.airDensity = ATM.Density;
in.airDensityCrit = ATMcrit.Density;
%in.cruiseSpeed = obj.Aircraft.Requirements.CruiseSpeed;
in.Vmo = (obj.Aircraft.Requirements.CruiseMach+0.04)*ATMcrit.SpeedOfSound;

% mach = obj.Aircraft.Requirements.CruiseMach;
% AeroModule = obj.Controller.getModuleHandle('AVLAero');
% AeroResults = obj.Controller.getModuleResults('AVLAero');
% polar = AeroModule.getTrimmedPolar(mach, 0:12);
% cruiseCL = AeroResults.MTOMCruise.CLtot;

% multiplier = obj.ModuleInput.safetyFactor*2.5;

% alpha = interp1(polar.CL, polar.Alpha, cruiseCL*multiplier);
% trim = interp1(polar.CL, polar.elevator, cruiseCL*multiplier);

AVLResults = obj.Controller.getModuleResults('AVLVLM');
% in.AVLResults = AVLResults.DesignCruise.CLHigh;
in.AVLResults = AVLResults.DesignCruise.CLPullup;

% in.AeroLoads = AeroModule.getStripForces(mach, alpha, trim);

in.EMWETSpanwiseDataPoints = obj.Controller.getSetting('EMWETSpanwiseDataPoints');


if isa(WingPart{1},'BoxWing')
    FrontWing = WingPart{1}.FrontWing;
    RearWing = WingPart{1}.RearWing;
    in.WingPart = FrontWing;
    output = EMWETWeight.runEMWET(in);
    obj.Results.(removeSpaces(in.WingPart.Name)) = output;
    in.WingPart = RearWing;
    output = EMWETWeight.runEMWET(in);
    obj.Results.(removeSpaces(in.WingPart.Name)) = output;
    % Added 3/6
    % From Literature (Moghadasi and Divoux), the Vertical wing connector
    % takes up 8.11% of the weight of the horizontal wings combined
    obj.Results.MainWingConnector.Mass = 0.0811 * (obj.Results.FrontWing.Mass + obj.Results.RearWing.Mass);
else
    for i = 1:length(WingPart)
        in.WingPart = WingPart{i};
        output = EMWETWeight.runEMWET(in);
        obj.Results.(removeSpaces(WingPart{i}.Name)) = output;
    end
end

run@AnalysisModule(obj);

end
function run(obj)
% Function to analyze the lift curves of the plain and the wing with the
% optimal high lift devices using the ESDU 99031 data unit. 

% Module made by Jan Mariens on March 4, 2013

WingPart = obj.Aircraft.findPart('Wing');
if length(WingPart) > 1
    WingPart = WingPart{1};
end
eqWing = WingPart.equivalentWing;
N        = length(WingPart.Sections);

% Create input structure expected by the analysis module
Geom   = zeros(N,5);
af_dat = cell(1,N);

for i = 1:N
    Geom(i,1) = WingPart.Sections(i).Position(1) - WingPart.Position(1);
    Geom(i,2) = WingPart.Sections(i).Position(2) - WingPart.Position(1);
    Geom(i,3) = WingPart.Sections(i).Position(3) - WingPart.Position(1);
    Geom(i,4) = WingPart.Sections(i).Chord;
    Geom(i,5) = WingPart.Sections(i).Twist;
    
    af_dat{i} = strcat(WingPart.Sections(i).Name,'.dat');
end


airfoilDir = obj.Controller.getSetting('AirfoilDir');

% Copy airfoil .dat files to the analysis working directory
if ispc
    for i = 1:N
        [~,~] = jsystem(strcat('copy "Data\',airfoilDir,'\',af_dat{i},'" "External\ESDU99031\"') );
    end
else
    for i = 1:N
        [~,~] = jsystem(strcat('cp "Data/',airfoilDir,'/',af_dat{i},'" "External/ESDU99031/"'));
    end
end

FuselagePart = obj.Aircraft.findPart('Fuselage');

% Input generation for LiftCurve function
Input.Geom              = Geom;
Input.af_dat            = af_dat;
Input.WingPart          = WingPart;
Input.FuselagePart      = FuselagePart;
Input.CLmax_plain       = obj.Controller.getModuleResults('CleanCLmax');
if ~isfield(obj.Aircraft.PerformanceParameters,'CLmaxLanding')
    if strcmp(obj.Aircraft.Type,'BlendedWingBody')
        % Estimate with Fig 4.19 & 5.3 Raymer
        % Clean + (flap + slat) - (flap)
        sweep = eqWing.Sweep(0.25) * 1.3; % QC sweep, correction for higher t/c of BWB
        obj.Aircraft.PerformanceParameters.CLmaxLanding = ...
            raymerFigure53(sweep,1) + raymerFigure53(sweep,6) - raymerFigure53(sweep,5);
    else
        % Estimate with Fig 4.19 & 5.3 Raymer, CLmax for double slotted flap
        % and slat is taken. CLmax depends on sweep angle, angle depends on M
        Input.Performance.CLmaxLanding = raymerFigure53(eqWing.Sweep(0.25),6);
    end
else
    Input.Performance.CLmaxLanding = obj.Aircraft.PerformanceParameters.CLmaxLanding;
end

if ~isfield(obj.Aircraft.PerformanceParameters,'CLmaxTakeoff')
    Input.Performance.CLmaxTakeoff = Input.Performance.CLmaxLanding * 0.7; % Rough estimate;
else
    Input.Performance.CLmaxTakeoff = obj.Aircraft.PerformanceParameters.CLmaxTakeoff;
end


Input.HighLiftDevices   = obj.Controller.getModuleResults('HighLiftDevicesArea');
Input.Wing_ar           = eqWing.AR;

HighLiftDevicesAreaInut = obj.Controller.getModuleInput('HighLiftDevicesArea');

if isfield(HighLiftDevicesAreaInut,'ConfigurationHLD')
    Input.flap_comb = HighLiftDevicesAreaInut.ConfigurationHLD;
else
    Input.flap_comb = 'Combined';
end

if isfield(HighLiftDevicesAreaInut,'SpanwiseEndLEflaps')
    Input.SpanwiseEndTEflaps = HighLiftDevicesAreaInut.SpanwiseEndTEflaps;
else
    Input.SpanwiseEndTEflaps = 0.73;
end

if isfield(HighLiftDevicesAreaInut,'SpanwiseEndLEflaps')
    Input.SpanwiseEndLEflaps = HighLiftDevicesAreaInut.SpanwiseEndLEflaps;
else
    Input.SpanwiseEndLEflaps = 0.96;
end

if isfield(HighLiftDevicesAreaInut,'CLmaxSafetyMargin')
    Input.CLmaxSafetyMargin = HighLiftDevicesAreaInut.CLmaxSafetyMargin;
else
    Input.CLmaxSafetyMargin = 0.1;
end

landingDistance = obj.Aircraft.Requirements.LandingDistance;
stallSpeed = sqrt(landingDistance/0.5847);

Input.Aero.V_land       = 1.3*stallSpeed;
Input.Aero.V_to         = 1.2*Input.Aero.V_land;
if isfield(obj.Aircraft.Requirements,'MaxTakeOffLandingAltitude')
    Input.Aero.alt     = obj.Aircraft.Requirements.MaxTakeOffLandingAltitude;
else
    Input.Aero.alt     = 60; % CS-25.20
end

cd External
cd ESDU99031


Output  = LiftCurveCreator(Input);

cd ..
cd ..


obj.Results = Output;

run@AnalysisModule(obj);

end


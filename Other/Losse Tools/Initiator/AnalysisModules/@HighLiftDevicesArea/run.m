function [results] = run(obj)
% Function to analyze which HLD configuration (for both LE and TE devices)
% offers the best solution for current aircraft configuration to obtain the
% required CL during landing and take-off. Calculations include a safety
% factor of 0.1 on the max lift coefficients of the plain wing
% configuration. Note that the presence of fuselage is not take into
% account because of its complexity.

% Module made by Jan Mariens on January 26, 2013

WingPart = obj.Aircraft.findPart('Wing');
if length(WingPart) > 1
    WingPart = WingPart{1};
end
N        = length(WingPart.Sections);

% Create input structure expected by the analysis module
Geom   = zeros(N,5);
af_dat = cell(1,N);

for i = 1:N
    Geom(i,1) = WingPart.Sections(i).Position(1) - WingPart.Position(1);
    Geom(i,2) = WingPart.Sections(i).Position(2) - WingPart.Position(2);
    Geom(i,3) = WingPart.Sections(i).Position(3) - WingPart.Position(3);
    Geom(i,4) = WingPart.Sections(i).Chord;
    Geom(i,5) = WingPart.Sections(i).Twist;
    
    af_dat{i} = strcat(WingPart.Sections(i).Name,'.dat');
end


airfoilDir = obj.Controller.getSetting('AirfoilDir');


% Get information where engines are installed
EngineParts = obj.Aircraft.findPart('Engine');
Neng = length(EngineParts);
engineLocations = cellfun(@(E) E.Location, EngineParts,'UniformOutput',false);
locations =  cellfun(@(x) removeSpaces(x), engineLocations,'UniformOutput',false);
Eng_loc = cellfun(@(P) class(obj.Aircraft.Parts.(P)), locations,'UniformOutput',false);
Neng_wing = sum(ismember(Eng_loc,'Wing'));

FuselagePart = obj.Aircraft.findPart('Fuselage');
MainWing = obj.Aircraft.findPart('MainWing');

spar_pos        = MainWing.SparPositions;

% Plotting TE and LE devices (yes/no)
plotting     = 'yes';

% % Copy airfoil .dat files to the analysis working directory
% if ispc
%     for i = 1:N
%         [~,~] = jsystem(strcat('copy "Data\',airfoilDir,'\',af_dat{i},'" "External\HLD_calculation\"') );
%     end
% else
%     for i = 1:N
%         [~,~] = jsystem(strcat('cp "Data/',airfoilDir,'/',af_dat{i},'" "External/HLD_calculation/"'));
%     end
% end


% Input combining for hld_analysis.m file calculations
Input.Geom              = Geom;
Input.af_dat            = af_dat;
Input.WingPart          = WingPart;
Input.FuselagePart      = FuselagePart;
Input.EngineParts       = EngineParts; 
Input.Neng              = Neng;
Input.Eng_loc           = Eng_loc;
Input.CLmax_plain       = obj.Controller.getModuleResults('CleanCLmax');
% Input.Performance       = obj.DependentModules.PerformanceEstimation.Results;
Input.SparPos           = spar_pos;
Input.plotting          = plotting;

if isfield(obj.ModuleInput,'ConfigurationHLD')
    Input.flap_comb = obj.ModuleInput.ConfigurationHLD;
else
    Input.flap_comb = 'combined';
end

if isfield(obj.ModuleInput,'SpanwiseEndLEflaps')
    Input.SpanwiseEndTEflaps = obj.ModuleInput.SpanwiseEndTEflaps;
else
    Input.SpanwiseEndTEflaps = 0.73;
end

if isfield(obj.ModuleInput,'SpanwiseEndLEflaps')
    Input.SpanwiseEndLEflaps = obj.ModuleInput.SpanwiseEndLEflaps;
else
    Input.SpanwiseEndLEflaps = 0.96;
end

if isfield(obj.ModuleInput,'CLmaxSafetyMargin')
    Input.CLmaxSafetyMargin = obj.ModuleInput.CLmaxSafetyMargin;
else
    Input.CLmaxSafetyMargin = 0.1;
end

cd External
cd HLD_area

% Run the module
Output = hld_positioning(Input);

% if ispc
%     dos('del *.dat');
% else
%     dos('rm *.dat');
% end

cd ..
cd ..

obj.Results = Output;

run@AnalysisModule(obj);

end


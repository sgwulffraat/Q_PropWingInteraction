function [out] = runEMWET(in)
%RUNEMWET Runs the EMWET program for a wing

%% Calculate parameters
n = length(in.WingPart.Sections);
chords = in.WingPart.getChords;

if in.WingPart.Symmetric
    halfSpan = in.WingPart.Span/2;
    halfPlanform = in.WingPart.planform/2;
else
    halfSpan = in.WingPart.Span;
    halfPlanform = in.WingPart.planform;
end

Materials = [Material(in.moduleInput.UpperPanelMaterial) ...
    Material(in.moduleInput.LowerPanelMaterial) ...
    Material(in.moduleInput.FrontSparMaterial) ...
    Material(in.moduleInput.RearSparMaterial)];

numberOfEngines = 0;
if isfield(in,'Engines')
    rem = 0;
    for i = 1:length(in.Engines)
        if strcmp(in.Engines{i-rem}.Location,in.WingPart.Name)
            numberOfEngines = numberOfEngines + 1;
        else
            % remove engines from list which are not attached to the wing
            in.Engines(i-rem) = [];
            rem = rem + 1;
        end
    end
end

if in.WingPart.Symmetric
    numberOfEngines = numberOfEngines/2;
end

%% write init file
slash = filesep;
id = randstr(10);

fid = fopen(strcat('External',slash,'EMWET',slash,id,'_wing.init'),'wt');
% MTOM Zero-Fuel-Mass
if ~isempty(in.WingPart.FuelTank.SpanPosition)
    fprintf(fid,'%g %g\n',in.weightResults.Total.MTOM,in.weightResults.Total.ZFM);
else
    fprintf(fid,'%g %g\n',in.weightResults.Total.MTOM,in.weightResults.Total.MTOM);
end
% maximum load factor
fprintf(fid,'%g\n',in.moduleInput.nMax);
% wing area, wing span, number of sections for defining planform and number
% of airfoils
fprintf(fid,'%g %g %g %g\n',halfPlanform*2,halfSpan*2,n,n);
% wing sections
for i = 1:n
    fprintf(fid,'%g %s_section%u\n',in.WingPart.SectionPositions(i),id,i);
end
% chord, x, y, z, front spar and rear spar position
sparLocations = in.WingPart.getSparLocations;
for i = 1:n
    LEpos = in.WingPart.getPosOnLeadingEdge(in.WingPart.SectionPositions(i));
    LEpos = LEpos - in.WingPart.Position;
    if in.WingPart.Mirror
        LEpos = LEpos.*[1 -1 1];
    end
    frontMainSpar = sparLocations(i,1);
    rearMainSpar = sparLocations(i,1+find(~isnan(sparLocations(i,2:end)),1,'first'));
    fprintf(fid,'%g %g %g %g %g %g\n',chords(i),LEpos(1),LEpos(2),LEpos(3),...
        frontMainSpar,rearMainSpar);
end
% start and end location of the fuel tank
if ~isempty(in.WingPart.FuelTank.SpanPosition)
    fuelTankSpanPosition = in.WingPart.FuelTank.SpanPosition;
else
    fuelTankSpanPosition = [1e-6 2e-6]; % fix since zero fuel is not allowed
end
fprintf(fid,'%g %g\n',fuelTankSpanPosition(1),fuelTankSpanPosition(2));
% number of engines per half-wing
fprintf(fid,'%g\n',ceil(numberOfEngines));
% spanwise location and weight of installed engine
if numberOfEngines > 0
    for i = 1:length(in.Engines)
        % only using same side engines
        pointOnWing = in.WingPart.getPosOnLeadingEdge(0.5);
        if sign(in.Engines{i}.Position(2)) == sign(pointOnWing(2))
            location = abs((in.Engines{i}.Position(2) - in.WingPart.Position(2)) / halfSpan);
            fprintf(fid,'%g %g\n',location,in.engineMass);
        end
    end
end
% Young’s modulus, density, tensile and compressive yield stresses
for i = 1:4
    fprintf(fid,'%g %g %g %g\n', ...
        Materials(i).YoungModulus, Materials(i).Density, ...
        Materials(i).TensileYieldStrength, Materials(i).CompressiveYieldStrength);
end

fprintf(fid,'%g %g\n',in.moduleInput.StiffenedPanelEfficiencyFactor,in.moduleInput.RibPitch);
fprintf(fid,'0\n');

fclose(fid);

%% write load file

if in.WingPart.Symmetric
    halfspan = in.WingPart.Span/2;
else
    halfspan = in.WingPart.Span;
end

% get data from AVL
wingResult = in.AVLResults.Surfaces.(removeSpaces(in.WingPart.Name));
%wingResult = in.AeroLoads.(removeSpaces(in.WingPart.Name));
y = linspace(0,1,in.EMWETSpanwiseDataPoints);
%loadYLoc = (wingResult.y-in.WingPart.Position(2))/halfspan;

loadYLoc = (wingResult.Y-in.WingPart.Position(2))/halfspan;
if in.WingPart.Mirror
    loadYLoc = -loadYLoc;
end

multiplier = in.moduleInput.safetyFactor;%*(2.5/in.AVLResults.n);

% Cl = interp1(loadYLoc,wingResult.cl,y,'spline');
% chord = interp1(loadYLoc,wingResult.chord,y,'spline');
% Cm = interp1(loadYLoc,wingResult.cm,y,'spline');
% Clc = Cl .* chord;

Cl = interp1(loadYLoc,wingResult.Cl,y,'spline')*multiplier;
Clc = interp1(loadYLoc,wingResult.Clc,y,'spline')*multiplier;
Cm = interp1(loadYLoc,wingResult.Cm,y,'spline')*multiplier;
cTest = interp1(loadYLoc,wingResult.Chord,y,'spline');
c = Clc ./ Cl;

    %Case emwet -> 2.5g pull up at Mmo/Vmo and the respective altitude!;
    %whichever is more critical
    %e.g. for A320
    %       SL - 25,000     25,000 - 39000 
    %Vmo/Mmo    350             .82 
       
    %from quick calculation for A320, critical case would be Vmo @  25000ft for A320
    % which is roughly equivalent to Mcr + 0.04 @ Hcruise + 3000ft
    %For many aircraft Mmo ~= 0.04+Mcr; @~hcr+3000ft


%emwet internally uses Vcruise here at cruise altitude, but AVL is at
%different CL, computed at different altitude and speed!!
%q = 0.5*in.airDensity*in.cruiseSpeed^2;
q = 0.5*in.airDensityCrit*in.Vmo^2;
l = Clc*q;
% m = Cm.*chord.*q;
m = Cm.*cTest.*q;

fid = fopen(strcat('External',slash,'EMWET',slash,id,'_wing.load'),'wt');
for i = 1:length(y)
    fprintf(fid,'%g %g %g\n',y(i),l(i),m(i));
end
fclose(fid);

%% write wing section data
for i = 1:n
    U = in.WingPart.Sections(i).SourceData(:,1);
    V = in.WingPart.Sections(i).SourceData(:,2);
    AFtc = in.WingPart.Sections(i).TcRatio;
    tc = in.WingPart.TcRatios(i);
    V = V.* (tc/AFtc);
    fid = fopen(strcat('External',slash,'EMWET',slash,id,'_section',num2str(i),'.dat'),'wt');
    for j = 1:length(U)
        fprintf(fid,'%g %g\n',U(j),V(j));
    end
    fclose(fid);
end

%% run EMWET
try
    cd External
    cd EMWET
    EMWET(strcat(id,'_wing'));
    cd ..
    cd ..    
catch err
    cd ..
    cd ..
    rethrow(err);
end

%% read output file
fid = fopen(strcat('External',slash,'EMWET',slash,id,'_wing.weight'),'r');
wholeFile = textscan(fid,'%[^\n\r]');
fclose(fid);
wholeFile = wholeFile{1};
out.Mass = str2double(wholeFile{1}(23:end));
if ~in.WingPart.Symmetric
    out.Mass = out.Mass/2;
end
n = length(wholeFile) - 2;

out.SpanPos = zeros(1,n);
out.Chord = zeros(1,n);
out.tu = zeros(1,n);
out.tl = zeros(1,n);
out.tfs = zeros(1,n);
out.trs = zeros(1,n);

for i = 1:n
    currentLine = sscanf(wholeFile{i+2},'%f %f %f %f %f %f');
    out.SpanPos(i) = currentLine(1);
    out.Chord(i) = currentLine(2);
    out.tu(i) = currentLine(3);
    out.tl(i) = currentLine(4);
    out.tfs(i) = currentLine(5);
    out.trs(i) = currentLine(6);
end

EMWETPath = strcat('External',filesep,'EMWET',filesep);
delete([id '_wing.init'],[id '_wing.load'],[id '_*.dat']);
delete([EMWETPath id '_wing.init']);
delete([EMWETPath id '_wing.load']);
delete([EMWETPath id '_section*']);
delete([EMWETPath id '_wing.weight']);

end

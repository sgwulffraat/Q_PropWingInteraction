function run(obj)
%RUN Run method of the ReportWriter module

%% Create directory
% Set filename
obj.FileName = removeSpaces(obj.Aircraft.Name);

% Create directory
if ~exist('Reports','dir')
    mkdir('Reports');
end

directory = ['Reports/' obj.FileName];
if ~exist(directory,'dir')
    mkdir(directory);
end

%% Create top front side and 3d view

obj.showMessage('Creating Plots...');

% plot axis shifted by xDispl, zDispl
%xDispl = 0.05*obj.Aircraft.findPart('MainPart').Length;
%zDispl = 1.2*obj.Aircraft.findPart('MainPart').Height;

MainWings = obj.Aircraft.findPart('MainWing',true);
% if length(MainWings) == 1
%     span = MainWings{1}.Span;
% else
%     dP = abs(MainWings{1}.getPosOnLeadingEdge(1) - MainWings{2}.getPosOnLeadingEdge(1));
%     span = dP(2);
% end
FuselagePart = obj.Aircraft.findPart('Fuselage');
% VTPart = obj.Aircraft.findPart('VerticalTail');
% if length(VTPart) > 1 && ~isempty(VTPart)
%     VTPart = VTPart{1};
%     VTtop = VTPart.getPosOnTrailingEdge(1);
% end
PT = obj.Controller.getModuleHandle('PlotTool');

% top
h = PT.plotGeometry('all',true);
view(0,90);
axis(axis*1.1);
xlabel('Fuselage station, x [m]');
ylabel('Butt line, y [m]');
zlabel('Water line, z [m]');
axis tight
axis on
grid on

PlotTool.addPlot(h,'TopView',class(obj));

% front view
h = PT.plotGeometry('all',true);
view(-90,0);
xlabel('Fuselage station, x [m]');
ylabel('Butt line, y [m]');
zlabel('Water line, z [m]');
axis tight
axis on
grid on

% add dimensions
%     text(0,0,VTtop(3) + 7,...
%         [num2str(span) ' m'],'HorizontalAlignment','center');
%     [~,fy] = dsxy2figxy([0 0],[VTtop(3)+5 VTtop(3)+5]);
%     axpos = get(gca,'Position');
%     fx = [(axpos(1) + 1-axpos(2))/2 axpos(1)]; % fix because dsxy2figxy can't handle 3D-plots
%     annotation('arrow',fx,fy);
%     fx = [(axpos(1) + 1-axpos(2))/2 1-axpos(2)];
%     annotation('arrow',fx,fy);

PlotTool.addPlot(h,'FrontView',class(obj));

% side view
h = PT.plotGeometry('all',true);
view(0,0);
xlabel('Fuselage station, x [m]');
ylabel('Butt line, y [m]');
zlabel('Water line, z [m]');
axis tight
axis on
grid on

%     text(FuselagePart.Length/2,0,VTtop(3)+7,[num2str(FuselagePart.Length) 'm'],'HorizontalAlignment','center');
%
%     [fx,fy] = dsxy2figxy([FuselagePart.Position(1) + FuselagePart.Length/2 ...
%         FuselagePart.Position(1)],[VTtop(3)+2 VTtop(3)+2]);
%     annotation('arrow',fx,fy);
%     [fx,fy] = dsxy2figxy([FuselagePart.Position(1)+FuselagePart.Length/2 ...
%         VTtop(1)],[VTtop(3)+2 VTtop(3)+2]);
%     annotation('arrow',fx,fy);

PlotTool.addPlot(h,'SideView',class(obj));

% 3d view
h = PT.plotGeometry('all',true);
view(-60,15);
axis on
grid on

PlotTool.addPlot(h,'3DView',class(obj));

%% Create detail geometry plots
MainWing = MainWings{1};

h = PT.plotGeometry({MainWing.Name,'Fueltank'},false,0);
view(-35,35);
axis on
grid on
xlabel('FS, x [m]');
ylabel('BL, y [m]');
zlabel('WL, z [m]');

PlotTool.addPlot(h,'WingFueltank',class(obj));


h = PT.plotGeometry(FuselagePart.Name,false,0);
view(-60,5);
axis on
grid on
xlabel('FS, x [m]');
ylabel('BL, y [m]');
zlabel('WL, z [m]');

PlotTool.addPlot(h,'FuselageDetail',class(obj));

% if PLG.Completed
%     % front view with landing gear
%     GearResults = obj.Controller.getModuleResults('PositionLandingGear');
%     
%     h = figure;
%     hold on
%     
%     wingPart = obj.Aircraft.findPart('MainWing');
%     if length(wingPart) > 1
%         wingPart = wingPart{1};
%     end
%     TipTE = wingPart.getPosOnTrailingEdge(1);
%     WingBogeyPos = GearResults.MainGear.WingBogeyPositionRight;
%     y2 = [WingBogeyPos(2) TipTE(2)];
%     z2 = [0 tand(GearResults.Phi_wing)*(TipTE(2)-WingBogeyPos(2))] + WingBogeyPos(3)+zDispl;
%     h1 = plot3([0 0],y2,z2,'-.','Color',[0 0 1]);
%     hLegend(1) = h1;
%     LegendStr(1) = {['wing clearance angle ' num2str(GearResults.Phi_wing,2) ' deg']};
%     if isfield(GearResults,'Phi_nacelle')
%         z3 = [0 tand(GearResults.Phi_nacelle)*(TipTE(2)-WingBogeyPos(2))] + WingBogeyPos(3)+zDispl;
%         h2 = plot3([0 0],y2,z3,'--','Color',[1 0 0]);
%         hLegend(2) = h2;
%         LegendStr(2) = {['engine clearance angle ' num2str(GearResults.Phi_nacelle,2) ' deg']};
%     end
%     legend(hLegend,'String',LegendStr,'Location','NorthOutside');
%     
%     obj.plotGeometry('all',true);
%     view(-90,0);
%     
%     xlabel('Fuselage station, x [m]');
%     ylabel('Butt line, y [m]');
%     zlabel('Water line, z [m]');
%     axis tight
%     axis on
%     grid on
%     axis equal
%     hold off
%     
%     PlotTool.addPlot(h,'GearDetailFront',class(obj));
%     
%     % side view with landing gear
%     h = figure;
%     hold on
%     
%     FusePart = obj.Aircraft.findPart('Fuselage');
%     FuseLength = FusePart.Length;
%     
%     if isfield(GearResults.MainGear,'FuseBogeyType')
%         FuseBogeyPos = GearResults.MainGear.FuseBogeyPositionRight;
%         BogeyPos = FuseBogeyPos;
%     else
%         BogeyPos = WingBogeyPos;
%     end
%     x2 = [BogeyPos(1) FuseLength] + xDispl;
%     z2 = [0 tand(GearResults.theta)*(FuseLength-BogeyPos(1))] + BogeyPos(3)+zDispl;
%     z3 = [0 tand(GearResults.thetaLOF)*(FuseLength-BogeyPos(1))] + BogeyPos(3)+zDispl;
%     plot3(x2,[0 0],z2,'--','Color',[1 0 0]);
%     plot3(x2,[0 0],z3,'-.','Color',[0 0 1]);
%     legend(['scrape angle ' num2str(GearResults.theta,2) ' deg'], ...
%         ['LOF angle ' num2str(GearResults.thetaLOF,2) ' deg'], ...
%         'Location','NorthOutside');
%     
%     obj.plotGeometry('all',true);
%     view(0,0);
%     xlabel('Fuselage station, x [m]');
%     ylabel('Butt line, y [m]');
%     zlabel('Water line, z [m]');
%     axis tight
%     axis on
%     grid on
%     axis equal
%     hold off
%     
%     PlotTool.addPlot(h,'SideView',class(obj));
%     
%     % 3d view
%     h = figure;
%     hold on
%     obj.plotGeometry('all',true);
%     view(-60,15);
%     axis on
%     grid on
%     axis equal
%     hold off
%     
%     PlotTool.addPlot(h,'3DView',class(obj));
% end

%% Create EPS files and check modules

obj.showMessage('Generating EPS files...');

loadingHandle = obj.Controller.getModuleHandle('WingThrustLoading');
if loadingHandle.Completed
    obj.makeEPS('WingThrustLoading');
end

% tornadoHandle = obj.Controller.getModuleHandle('TornadoVLM');
% hasTornado = false;
% if tornadoHandle.Completed
%     obj.makeEPS('TornadoVLM');
%     hasTornado = true;
% end

% if weightHandle.UsePositionLandingGear
%     obj.makeEPS('PositionLandingGear');
% end

performanceHandle = obj.Controller.getModuleHandle('PerformanceEstimation');
if performanceHandle.Completed
    obj.makeEPS('PerformanceEstimation');
end

WR = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
AVLResults = obj.Controller.getModuleResults('AVLVLM');

CG_MTOM = WR.TotalCGHarmonic;
CG_OEM = WR.OEM_CG;
CG_ZFM = WR.ZFM_CG;
Xnp = AVLResults.DesignCruise.Cruise.Xnp;
CGmin = WR.CGfly(1,:);
CGmax = WR.CGfly(2,:);

% CG location on top view
% top
D = (FuselagePart.Diameter/2 * FuselagePart.Height/2);
zPos = FuselagePart.Position(3) + (D)*1.1;
figure
hold on
scatter3(CG_MTOM(1),CG_MTOM(2),zPos,'r','filled');
scatter3(CG_OEM(1),CG_OEM(2),zPos,'b','filled');
scatter3(CG_ZFM(1),CG_ZFM(2),zPos,'g','filled');
scatter3(Xnp,0,zPos,'k','filled');
line([CGmin(1) CGmax(1)],[CGmin(2) CGmax(2)],[zPos zPos],'Color',[1 0 0],'LineWidth',1);
hold off
legend('CG at MTOM','CG at OEM','CG at ZFM','X_{np}');
xlabel('Fuselage station, x [m]');
ylabel('Butt line, y [m]');
zlabel('Water line, z [m]');
h=PT.plotGeometry('all',true,0.1,false);
view(0,90);
grid on
axis equal

PlotTool.addPlot(h,'CGLocation',class(obj));

obj.makeEPS(class(obj));

%% Create LaTeX file

obj.showMessage('Generating PDF...');

global versionString

latexFile = [directory '/' obj.FileName '.tex'];

fid = fopen(latexFile,'w');
obj.FileHandle = fid;

%% Write LaTeX header

packages = {'a4wide','color','graphicx','caption','subcaption','SIunits'};

fprintf(fid,'\\documentclass[a4paper,11pt]{article}\n');
cellfun(@(pname) fprintf(fid,'\\usepackage{%s}\n',pname), packages);
fprintf(fid,'\\usepackage[section]{placeins}\n');

fprintf(fid,'\\setlength{\\parindent}{0pt}\n');

fprintf(fid,'\\begin{document}\n');

fprintf(fid,'\\title{\\color{red}%s}\n',obj.Aircraft.Name);
fprintf(fid,'\\author{\\color{blue}%s}\n',['Initiator version ' num2str(versionString)]);
fprintf(fid,'\\date{\\color{blue}\\today}\n');
fprintf(fid,'\\maketitle\n');

%% Aircraft geometry

fprintf(fid,'\\begin{figure}[h]\n\\centering\n');
fprintf(fid,'\\begin{subfigure}[b]{0.45\\textwidth}\n\\centering\n');
fprintf(fid,'\\includegraphics[width=\\textwidth]{%s}\n','TopView');
fprintf(fid,'\\caption{%s}\n','Top view');
fprintf(fid,'\\end{subfigure}\n');
fprintf(fid,'\\begin{subfigure}[b]{0.45\\textwidth}\n\\centering\n');
fprintf(fid,'\\includegraphics[width=\\textwidth]{%s}\n','FrontView');
fprintf(fid,'\\caption{%s}\n','Front view');
fprintf(fid,'\\end{subfigure}\n');
fprintf(fid,'\\begin{subfigure}[b]{0.45\\textwidth}\n\\centering\n');
fprintf(fid,'\\includegraphics[width=\\textwidth]{%s}\n','SideView');
fprintf(fid,'\\caption{%s}\n','Side view');
fprintf(fid,'\\end{subfigure}\n');
fprintf(fid,'\\begin{subfigure}[b]{0.45\\textwidth}\n\\centering\n');
fprintf(fid,'\\includegraphics[width=\\textwidth]{%s}\n','3DView');
fprintf(fid,'\\caption{%s}\n','3D view');
fprintf(fid,'\\end{subfigure}\n');
fprintf(fid,'\\caption{%s}\n','Aircraft geometry (all dimensions in meters)');
fprintf(fid,'\\end{figure}\n');

%% General Characteristics
idx = obj.Aircraft.MissionRequirements.DefaultMissionNo;

fprintf(fid,'\\section{General Characteristics}\n');

fprintf(fid,'Aircraft ``%s'''' generated by the Initiator version %s.\n',obj.Aircraft.Name,num2str(versionString));
fprintf(fid,'The aircraft is a %s aircraft with a wing aspect ratio of %s.\n',...
    lower(obj.Aircraft.Type),num2str(obj.Aircraft.ConfigurationParameters.WingAspectRatio));
fprintf(fid,'The aircraft is designed to transport %s passengers with a total payload mass of %skg over %skm.',...
    num2str(obj.Aircraft.MissionRequirements.Mission{idx}.Pax),num2str(obj.Aircraft.MissionRequirements.Mission{idx}.PayloadMass),num2str(obj.Aircraft.MissionRequirements.Mission{idx}.Range));

%% Specification
fprintf(fid,'\\pagebreak\n');
fprintf(fid,'\\section{Specification}\n');
nMissions = length(obj.Aircraft.MissionRequirements.Mission);
for i = 1:nMissions
    requirements = fieldnames(obj.Aircraft.MissionRequirements.Mission{i});
    nRequirements = length(requirements);
    table = {};
    n = 1;
    for j = 1:nRequirements
        switch requirements{j}
            case {'Altitude','LandingDistance','TakeOffDistance','ServiceCeiling','AbsoluteCeiling'}
                unit = 'm';
            case 'Range'
                unit = 'km';
            case {'PayloadMass','CargoMass'}
                unit = 'kg';
            case {'CruiseMach','Pax'}
                unit = '-';
            otherwise
                continue
        end
        table(n,:) = {requirements{j},...
            num2str(obj.Aircraft.MissionRequirements.Mission{i}.(requirements{j})),unit};
        n = n + 1;
    end
    obj.writeTable(table,obj.Aircraft.MissionRequirements.Mission{i}.Name);
end

%% Performance
if performanceHandle.Completed
    
    performanceResults = obj.Controller.getModuleResults('PerformanceEstimation');
    
    fprintf(fid,'\\section{Operational Performance}\n');
    loadingResults = obj.Controller.getModuleResults('WingThrustLoading');
    
    obj.writeFigure('WingLoadingDiagram','Loading Diagram',12);
    
    if isfield(loadingResults,'WS')
        WS = loadingResults.WS;
    else
        WS = WR.HarmonicMission.MTOM / obj.Aircraft.Reference.Area;
    end
    
    % TurboFan or TurboProp
    EngineType = obj.Aircraft.Parts.Engine1.Type;
    switch EngineType
        
        case 'TurboFan'
            TurboFan = true;
            if isfield(loadingResults, 'TW')
                TW = loadingResults.TW;
            else
                TW = performanceResults.TW;
            end
            
        case {'TurboProp', 'DuctedFan'}  
            TurboFan = false;
            if isfield(loadingResults, 'WP')
                WP = loadingResults.WP;
            end
    end
    
    fprintf(fid,'Result:\n');
    fprintf(fid,'Wing loading at MTOM: %s \\newtonpersquaremetre\\\\\n',num2str(WS,4));
    if TurboFan
        fprintf(fid,'Thrust-to-weight ratio : %s -\n\n',num2str(TW,3));
    else
        fprintf(fid,'Power Loading %s -\n\n',num2str(WP,3));
    end

    
    % round all weight results
    totalFields = fieldnames(WR.HarmonicMission);
    for i = 1:length(totalFields)
        if length(WR.HarmonicMission.(totalFields{i})) == 1
            WR.HarmonicMission.(totalFields{i}) = round(WR.HarmonicMission.(totalFields{i})/10)*10;
        end
    end
    
    table = {};
    table(1,:) = {'$L/D_{\text{cruise}}$', num2str(performanceResults.CruiseLD,3) , '-'};
    table(2,:) = {'Cruise altitude', num2str(obj.Aircraft.Requirements.Altitude,5) , 'm'};
    table(3,:) = {'Harmonic range', num2str(round(performanceResults.HarmonicRange/10)*10) , 'km'};
    table(4,:) = {'Ferry range', num2str(round(performanceResults.FerryRange/10)*10) , 'km'};
    if performanceResults.MaxFuelRange ~= performanceResults.FerryRange
        table(5,:) = {'Maximum fuel range', num2str(round(performanceResults.MaxFuelRange/10)*10) , 'km'};
    end
    
    obj.writeTable(table,'Performance results');
    obj.writeFigure('PayloadRange','Payload-Range',9);
    obj.writeFigure('ManoeuvreDiagram','V-n diagram',8);
end

%% Weight results
fprintf(fid,'\\section{Weight estimation}\n');

table = {};
table(1,:) = {'Maximum take-off mass',num2str(WR.HarmonicMission.MTOM),'kg'};
table(end+1,:) = {'Operational empty mass',num2str(WR.OEM),'kg'};
table(end+1,:) = {'Design landing mass',num2str(WR.HarmonicMission.DLM),'kg'};
table(end+1,:) = {'Maximum landing mass',num2str(WR.HarmonicMission.MLM),'kg'};
table(end+1,:) = {'Maximum ramp mass',num2str(WR.HarmonicMission.MRM),'kg'};
table(end+1,:) = {'Maximum fuel mass (ferry)',num2str(WR.FerryMission.FM,2),'kg'};
table(end+1,:) = {'Harmonic range mission:','',''};
table(end+1,:) = {'Payload mass',num2str(WR.HarmonicMission.PLM),'kg'};
table(end+1,:) = {'Total fuel mass',num2str(WR.HarmonicMission.FM,2),'kg'};
nM = length(WR.InputMissions);
% if nM==1
%     WR.InputMissions = {WR.InputMissions};
% end
for i = 1:nM
    mission = obj.Aircraft.MissionRequirements.Mission{i};
    table(end+1,:) = {[mission.Name ' mission:'],'',''};
    table(end+1,:) = {'Payload mass',num2str(WR.InputMissions{i}.PLM),'kg'};
    table(end+1,:) = {'Total fuel mass',num2str(WR.InputMissions{i}.FM,2),'kg'};
    FM_reserve = WR.InputMissions{i}.FFReserve*WR.InputMissions{i}.TOM;
    table(end+1,:) = {'Reserve fuel mass',num2str(FM_reserve,2),'kg'};
end

obj.writeTable(table,'Mass summary');

obj.writeFigure('PieChart','Mass distribution',8);

C2WE = obj.Controller.getModuleHandle('Class2WeightEstimation');
names = fieldnames(WR.Parts);
% filter out systems
names = names(~ismember(names,{'Systems','OperationalItems'}));
n = length(names);
table = cell(n,3);
for i = 1:length(names)
    M = C2WE.sumStruct(WR.Parts.(names{i}));
    table(i,:) = {names{i},num2str(round(M.Mass)),'kg'};
end

names = fieldnames(WR.Parts.Systems);
for i = 1:length(names)
    table(n+i,:) = {names{i},num2str(round(WR.Parts.Systems.(names{i}).Mass)),'kg'};
end

obj.writeTable(table,'Component masses');

obj.writeFigure('LoadingDiagram','Loading diagram',8);
obj.writeFigure('CGLocation','CG location',8);

table = {};

table(1,:) = {'$X_{cg}$ (MTOM)', num2str(WR.TotalCGHarmonic(1),3),'\metre'};
table(end+1,:) = {'$X_{cg}$ (OEM)', num2str(WR.OEM_CG(1),3),'\metre'};
table(end+1,:) = {'$X_{cg}$ (ZFM)', num2str(WR.ZFM_CG(1),3),'\metre'};
table(end+1,:) = {'$X_{np}$', num2str(AVLResults.DesignCruise.Cruise.Xnp,3),'\metre'};
% table(end+1,:) = {'$SM$', num2str(round(AVLResults.StaticMargin*100)), '\%'};

obj.writeTable(table,'Centre-of-gravity locations');

%% Aerodynamics
fprintf(fid,'\\section{Aerodynamics}\n');
clmaxResults = obj.Controller.getModuleResults('CleanCLmax');

table = {};

table(1,:) = {'$C_{L,\text{cruise}}$', num2str(AVLResults.DesignCruise.Cruise.CL,2) , '-'};
table(end+1,:) = {'$C_{D,\text{cruise}}$', num2str(round(AVLResults.DesignCruise.Cruise.CL/performanceResults.CruiseLD*10000)), 'cts'};
table(end+1,:) = {'$L/D_{\text{cruise}}$', num2str(performanceResults.CruiseLD,3) , '-'};
table(end+1,:) = {'$C_{D_0}$ (Clean)', num2str(round(performanceResults.CD0Cruise*10000)), 'cts'};
table(end+1,:) = {'$C_{D_0}$ (Take-Off)', num2str(round(performanceResults.CD0TakeOff*10000)), 'cts'};
table(end+1,:) = {'$C_{D_0}$ (Landing)', num2str(round(performanceResults.CD0Landing*10000)), 'cts'};
table(end+1,:) = {'Oswald factor ($e$) (Clean)', num2str(performanceResults.OswaldCruise,3), '-'};
table(end+1,:) = {'Oswald factor ($e$) (Take-Off)', num2str(performanceResults.OswaldTakeOff,3), '-'};
table(end+1,:) = {'Oswald factor ($e$) (Landing)', num2str(performanceResults.OswaldLanding,3), '-'};
table(end+1,:) = {'$C_{L_\alpha}$', num2str(AVLResults.DesignCruise.Cruise.Derivatives.CLa,3), '\reciprocal\radian'};
table(end+1,:) = {'$C_{m_\alpha}$', num2str(AVLResults.DesignCruise.Cruise.Derivatives.Cma,3), '\reciprocal\radian'};
table(end+1,:) = {'$C_{L_{\text{max,clean}}}$', num2str(clmaxResults.CLmax,3), '-'};
table(end+1,:) = {'$C_{L_{\text{max,take-off}}}$', num2str(obj.Aircraft.PerformanceParameters.CLmaxTakeOff,3), '-'};
table(end+1,:) = {'$C_{L_{\text{max,landing}}}$', num2str(obj.Aircraft.PerformanceParameters.CLmaxLanding,3), '-'};

obj.writeTable(table,'Aerodynamic properties at cruise');

obj.writeFigure('DragPolars','Drag Polars',11);
obj.writeFigure('LiftLDcurve','Aerodynamic efficiency of the aircraft',11);
if hasTornado
    obj.writeFigure('WakeVisualisation','Wake Visualisation',10);
end

%% Propulsion
% engineHandle = obj.Controller.getModuleHandle('EngineModel');
fprintf(fid,'\\section{Propulsion}\n');

engineResults = obj.Controller.getModuleResults('EngineModel');
Engines = obj.Aircraft.findPart('Engine');

table = {};
table(1,:) = {'Number of engines', num2str(length(Engines)) , '-'};
table(2,:) = {'SFC$_{\text{cruise}}$', num2str(engineResults.CruiseSFC,3) , '\reciprocal\hour'};
if TurboFan
    table(3,:) = {'Bypass Ratio', num2str(Engines{1}.BypassRatio,3) , '-'};
else
    table(3,:) = {'Fan diameter', num2str(Engines{1}.FanDiameter,3) , '\metre'};
end
table(4,:) = {'Number of blades', num2str(Engines{1}.Fan.NoBlades,1) , '-'};
table(5,:) = {'Diameter', num2str(Engines{1}.Diameter,3) , '\metre'};
table(6,:) = {'Length', num2str(Engines{1}.Length,3) , '\metre'};

obj.writeTable(table,'Propulsion');

%% Geometry
fprintf(fid,'\\section{Aircraft Geometry}\n');

AllWings = obj.Aircraft.findPart('AllWings',true);

remove = [];
add = [];
for w = 1:length(AllWings)
    if isa(AllWings{w},'BoxWing')
        add = {AllWings{w}.FrontWing, AllWings{w}.RearWing};
        remove = w;
    end
end
AllWings(remove) = [];
AllWings = [AllWings add];

for w = 1:length(AllWings)
    CurrentWing = AllWings{w};
    
    airfoils = CurrentWing.Sections(1).Name;
    for i = 2:length(CurrentWing.Sections)
        airfoils = [airfoils ', ' CurrentWing.Sections(i).Name];
    end
    
    eqWing = CurrentWing.equivalentWing;
    
    table = {'Span',num2str(eqWing.Span,3),'\metre';...
        'Planform area',num2str(eqWing.S,4),'\squaremetre';...
        'MAC',num2str(eqWing.MAC,3),'\metre';...
        'Root Chord',num2str(eqWing.RootChord,3),'\metre';...
        'Root t/c',num2str(eqWing.RootTC,3),'-';...
        'Tip Chord',num2str(eqWing.TipChord,3),'\metre';...
        'Tip t/c',num2str(eqWing.TipTC,3),'-';...
        'Sections (root to tip)',airfoils,'';...
        'Sweep 0.25c',num2str(eqWing.Sweep(0.25),3),'\degree';...
        'Taper ratio',num2str(eqWing.Taper,3),'-';...
        'Twist',num2str(eqWing.Twist,2),'\degree';...
        'Dihedral',num2str(eqWing.Dihedral,2),'\degree';...
        };
    obj.writeTable(table,[CurrentWing.Name ' dimensions']);
end

FuselagePart = obj.Aircraft.findPart('Fuselage');
table = {'Length',num2str(FuselagePart.Length,3),'m';...
    'Diameter',num2str(FuselagePart.Diameter,3),'m';...
    'Nose Shape Factor',num2str(FuselagePart.NoseShapeFactor,3),'-';...
    'Tail Shape Factor',num2str(FuselagePart.TailShapeFactor,3),'-';...
    'Cabin Height',num2str(FuselagePart.CabinHeight,3),'m';...
    'Nose Length',num2str(FuselagePart.NoseLength,3),'m';...
    'Tail Length',num2str(FuselagePart.TailLength,3),'-';...
    'Aft Ratio Width',num2str(FuselagePart.AftRatioWidth,3),'-';...
    'Aft Ratio Height',num2str(FuselagePart.AftRatioHeight,3),'-';...
    };
obj.writeTable(table,[FuselagePart.Name ' dimensions']);

obj.writeFigure('WingFueltank','Fuel tank layout',10);

obj.writeFigure('FuselageDetail','Fuselage geometry; (blue = cargo ULDs, purple = floors)',10);


%% Landing gear
% if weightHandle.UsePositionLandingGear
%     fprintf(fid,'\\section{Landing Gear}\n');
%     
%     obj.writeFigure('GearFootprint','Landing gear footprint',8);
%     
%     N = GearResults.MainGear.MinNWheelsSolution;
%     table = cell(10,3);
%     
%     NoseWingWB = GearResults.MainGear.WingBogiePositionRight(1) - GearResults.NoseGear.Position(1);
%     WingWingTT = GearResults.MainGear.WingBogiePositionRight(2) * 2;
%     
%     table(1,1) = {'Nose gear track'};
%     table(1,2:3) = {num2str(GearResults.NoseGear.TyreTrack,3),'m'};
%     table(2,1) = {'Nose gear tyre size'};
%     table(2,2:3) = {GearResults.NoseGear.Tyre,'-'};
%     table(3,1) = {'Nose gear tyre pressure'};
%     table(3,2:3) = {num2str(GearResults.NoseGear.TyrePressure,3),'kPa'};
%     table(4,1) = {'Nose to wing gear wheelbase'};
%     table(4,2:3) = {num2str(NoseWingWB,3),'m'};
%     table(5,1) = {'Wing gear to wing gear track'};
%     table(5,2:3) = {num2str(WingWingTT,3),'m'};
%     table(6,1) = {'Weight on main gear group (aft cg)'};
%     table(6,2:3) = {num2str(GearResults.MainGear.LoadCGaft,3),'-'};
%     table(7,1) = {'Weight on main gear group (fwd cg)'};
%     table(7,2:3) = {num2str(GearResults.MainGear.LoadCGfwd,3),'-'};
%     table(8,1) = {'Wing main gear track'};
%     table(8,2:3) = {num2str(GearResults.MainGear.WingBogieTyreTrack(N),3),'m'};
%     table(9,1) = {'Wing main gear wheelbase'};
%     table(9,2:3) = {num2str(GearResults.MainGear.WingBogieWheelBase(N),3),'m'};
%     table(10,1) = {'Main gear tyre size'};
%     table(10,2:3) = {char(GearResults.MainGear.Tyre(N)),'-'};
%     table(11,1) = {'Main gear tyre pressure'};
%     table(11,2:3) = {num2str(GearResults.MainGear.TyrePressure(N),3),'kPa'};
%     if isfield(GearResults.MainGear,'FuseBogieType')
%         NoseFuseWB = GearResults.MainGear.FuseBogiePositionRight(1) - GearResults.NoseGear.Position(1);
%         FuseFuseTT = GearResults.MainGear.FuseBogiePositionRight(2) * 2;
%         table(12,1) = {'Nose to fuselage gear wheelbase'};
%         table(12,2:3) = {num2str(NoseFuseWB,3),'m'};
%         table(13,1) = {'Fuselage gear to fuselage gear track'};
%         table(13,2:3) = {num2str(FuseFuseTT,3),'m'};
%         table(14,1) = {'Fuselage main gear track'};
%         table(14,2:3) = {num2str(GearResults.MainGear.FuseBogieTyreTrack(N),3),'m'};
%         table(15,1) = {'Fuselage main gear wheelbase'};
%         table(15,2:3) = {num2str(GearResults.MainGear.FuseBogieWheelBase(N),3),'m'};
%     end
%     obj.writeTable(table,'Landing gear footprint');
%     
%     MRM = weightResults.HarmonicMission.MRM;
%     
%     table = cell(4,3);
%     
%     table(1,1) = {'Maximum ramp mass'};
%     table(1,2:3) = {num2str(MRM,3),'kg'};
%     table(2,1) = {'Nose gear static load at most fwd cg'};
%     table(2,2:3) = {num2str(GearResults.NoseGear.LoadCGfwd*MRM,3),'kg'};
%     table(3,1) = {'Nose gear max braking load'};
%     table(3,2:3) = {num2str(GearResults.NoseGear.LoadMaxBraking*MRM,3),'kg'};
%     table(4,1) = {'Wing gear static load at max aft cg'};
%     table(4,2:3) = {num2str(GearResults.MainGear.WingBogiePcntLoad(N)*MRM,3),'kg'};
%     if isfield(GearResults.MainGear,'FuseBogieType')
%         table(5,1) = {'Body gear static load at max aft cg'};
%         table(5,2:3) = {num2str(GearResults.MainGear.FuseBogiePcntLoad(N)*MRM,3),'kg'};
%     end
%     
%     obj.writeTable(table,'Maximum pavement loads');
%     
%     table = cell(4,2);
%     ACNsFlex = reshape(GearResults.MainGear.ACNsFlex,4,[]);
%     
%     table(1,:) = {'Subgrade D - CBR 3 (ultra low)',num2str(ACNsFlex(1,N),3)};
%     table(2,:) = {'Subgrade C - CBR 6 (low)',num2str(ACNsFlex(2,N),3)};
%     table(3,:) = {'Subgrade B - CBR 10 (medium)',num2str(ACNsFlex(3,N),3)};
%     table(4,:) = {'Subgrade A - CBR 15 (high)',num2str(ACNsFlex(4,N),3)};
%     
%     obj.writeTable(table,'Aircraft Classification Number (ACN) at MRM, flexible pavement');
%     
%     table = cell(4,2);
%     ACNsRigid = reshape(GearResults.MainGear.ACNsRigid,4,[]);
%     
%     table(1,:) = {'Subgrade D - k = 20 MN/m$^2$(ultra low)',num2str(ACNsRigid(1,N),3)};
%     table(2,:) = {'Subgrade C - k = 40 MN/m$^2$ (low)',num2str(ACNsRigid(2,N),3)};
%     table(3,:) = {'Subgrade B - k = 80 MN/m$^2$ (medium)',num2str(ACNsRigid(3,N),3)};
%     table(4,:) = {'Subgrade A - k = 150 MN/m$^2$ (high)',num2str(ACNsRigid(4,N),3)};
%     
%     obj.writeTable(table,'Aircraft Classification Number (ACN) at MRM, rigid pavement');
%     
%     obj.writeFigure('GearDetailFront','Front view',12);
%     
%     obj.writeFigure('GearDetailSide','Side view',12);
%     
%     obj.writeFigure('GearFeasibility','Main gear positioning feasibility plot',12);
%     
% end

fprintf(fid,'\\end{document}\n');

fclose(fid);
obj.FileHandle = [];

%% Run LaTeX
texLivePath = '/usr/texbin';
texfound = false;

if isunix
    % try discovering the latex binary
    [~,latex] = jsystem('which latex');
    [~,dviPdf] = jsystem('which dvipdfm');
    if isempty(latex)
        % try /usr/texbin (default install location of TeXLive)
        path = getenv('PATH');
        setenv('PATH',[path ':' texLivePath]);
        [~,latex] = jsystem('which latex');
        [~,dviPdf] = jsystem('which dvipdfm');
        if isempty(latex)
            latex = obj.Controller.getSetting('LaTeXExecutable');
            dviPdf = obj.Controller.getSetting('DVIPDFExecutable');
        else
            texfound = true;
        end
    else
        texfound = true;
    end
else
    latex = obj.Controller.getSetting('LaTeXExecutable');
    dviPdf = obj.Controller.getSetting('DVIPDFExecutable');
end

global interactive

returnDir = pwd;
cd(directory)

try
    if texfound
        if ismac
            fid = fopen('makepdf.sh','w');
            fprintf(fid,'#!/bin/sh\n');
            fprintf(fid,['cd ' pwd ';\n']);
            fprintf(fid,['latex -src -interaction=nonstopmode -src -interaction=nonstopmode ' obj.FileName '.tex;\n']);
            fprintf(fid,['dvipdfm ' obj.FileName '.dvi;\n']);
            fprintf(fid,'osascript -e ''tell application "Terminal" to quit'' & exit');
            jsystem('chmod +x makepdf.sh');
            fclose(fid);
            jsystem('open -a Terminal makepdf.sh -n -F -W');
            delete('makepdf.sh');
        else
            [~,~] = jsystem(['latex -src -interaction=nonstopmode ' obj.FileName '.tex']);
            [~,~] = jsystem(['dvipdfm ' obj.FileName '.dvi']);
        end
    else
        [~,~] = jsystem(['"' latex '" -src -interaction=nonstopmode ' obj.FileName '.tex']);
        [~,~] = jsystem(['"' dviPdf '" ' obj.FileName '.dvi']);
    end
    if interactive
        open([obj.FileName '.pdf']);
    end
catch
    obj.showMessage('LaTeX compilation failed!');
end

cd(returnDir)

end


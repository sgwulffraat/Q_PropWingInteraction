function run(obj)
%% Parasite drag estimation with the method described in Roskam Part VI
% Addition of laminar flow computations using XFOIL by JYB (2016)
%
% Currently, two settings are used to determine the transition point on an
% object. The ReTransition value is the default scaling between laminar and
% turbulent skin friction. If a lifting surface is swept lower than the
% CrossFlowSweepAngle setting, and the PDEdetail setting is true, xfoil
% is run with a viscid analysis to determine the transition point in a
% leading edge orthogonal reference frame.

%% Inputs

% Transition Reynolds numbers
ReTransition = obj.Controller.getSetting('ReTransition'); % Default value
Detail = obj.Controller.getSetting('PDEdetail'); % Toggle for xfoil analysis [wing, htail, vtail, nacelles]
AoAcruise = deg2rad(obj.Controller.getSetting('AoACruise'));
maxSweep = obj.Controller.getSetting('CrossFlowSweepAngle'); % Maximum sweep of LE below which laminar flow is checked with Xfoil
Turbulence = obj.Controller.getSetting('FreestreamTurbulence'); % Turbulence of freestream, determines the critical N-factor for Xfoil

% Freestream
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
q = 0.5*ATM.Density*(Mach*ATM.SpeedOfSound)^2;
Re_C = Mach*ATM.SpeedOfSound*ATM.Density/ATM.DynamicViscosity;

% Mid-cruise aircraft mass
weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
HM = weightResults.HarmonicMission;
MassCruise = sqrt(HM.MTOM*(HM.MTOM-HM.FM));

% Mid-cruise lift coefficient
CLcr = MassCruise*ATM.Gravity / (q * obj.Aircraft.Reference.Area);


if isfield(obj.ModuleInput,'CLs')
    % Drag module requirements
    CL = reshape(obj.ModuleInput.CLs,numel(obj.ModuleInput.CLs),1);
    
    % Transition trend, to be linear interpolated (=constant)
    TransitionSimple = [CL, repmat(ReTransition, length(CL),2)];
    
    % Convert CL to AoA using simple sweep theory
    MainWing = obj.Aircraft.findPart('MainWing'); % only the first wing
    if isa(MainWing,'BoxWing')
        equivalentWing = MainWing.FrontWing.equivalentWing;
    else
        equivalentWing = MainWing.equivalentWing;
    end
    
    QCsweep = equivalentWing.Sweep(0.25);
    CL_alpha = 2*pi*cosd(QCsweep);      % per radian
    CL0 = CLcr-CL_alpha*AoAcruise;      % CL at alpha=0
    AoA = (CL-CL0)./CL_alpha;           % radian
    
else
    % Just run the cruise CL
    CL = CLcr;
    AoA = AoAcruise;
    
    % Transition trend, to be linear interpolated (=constant)
    TransitionSimple = [ [0; CL], repmat(ReTransition,2,2) ];
    
end

%% Wing drag

% Get wing object(s), discard duplicates
Wings = obj.Aircraft.findPart('MainWing',true);

if isa(Wings{1},'BoxWing')
    [~,~,~,BoxWingParts] = Wings{1}.getGeometry;
    idx = cellfun(@(P) isa(P,'Wing'), BoxWingParts);
    Wings = BoxWingParts(idx);
    ConnectorPart = BoxWingParts(~idx);
else
    ConnectorPart = {};
end

Wings = [Wings ConnectorPart];

Components = struct;

CDf_wing = [];

for i = 1:length(Wings)
    if Detail(1) && isprop(Wings{i},'SweepsLE') && Wings{i}.SweepsLE(1) < maxSweep % Method does not work for high sweep angles
        Sec = Wings{i}.Sections(2);
        airfoil = Sec.Data;
        airfoil = airfoil.*(Wings{i}.meanAeroChord/Wings{i}.Sections(2).Chord); % Scale to represent MAC
        Re = Re_C*Wings{i}.meanAeroChord;
        QCsweep = Wings{i}.Sweeps(0.25);
        
        % Flap and aileron hinges are tripping points
        flapX_C = obj.Controller.getSetting('FlapXHinge');
        aileronX_C = obj.Controller.getSetting('aileronChordCoeff');
        Trip = repmat(min(flapX_C,1-aileronX_C),1,2);
        
        CLlimit = 0.8+Sec.TcRatio*3;
        CLwing = CL(CL>=0 & CL<=CLlimit);
        obj.Part = 'Main wing';
        [Transition] = obj.getTransitionPoint(CLwing,airfoil,Re,Mach,QCsweep(end),Turbulence,Trip);
    else
        Transition = TransitionSimple;
    end
    
    % Calculate drag
    [CDf_wing(:,i),SwetWing(i)] = obj.wingDrag(Wings{i},Transition,CL);
    name = removeSpaces(Wings{i}.Name);
    Components.(name).CDf = CDf_wing(:,i);
    %     Components.(name).CDw = CDw_wing(:,i);
    Components.(name).Transition = Transition;
end

%% Fuselage drag

% Get fuselage object(s)
Fuselages = obj.Aircraft.findPart('Fuselage',true);

CD0_fuselage = [];
CDb_fuselage = [];
CDl_fuselage = [];

for i = 1:length(Fuselages)
    % Calculate drag
    [CD0_fuselage(:,i),CDb_fuselage(:,i),CDl_fuselage(:,i),SwetFus(i)] = obj.fuselageDrag(Fuselages{i},ReTransition,AoA);
    name = removeSpaces(Fuselages{i}.Name);
    Components.(name).CD0 = CD0_fuselage(:,i);
    Components.(name).CDb = CDb_fuselage(:,i);
    Components.(name).CDl = CDl_fuselage(:,i);
end

if strcmp(obj.Aircraft.Type,'BlendedWingBody')
    obj.Controller.getFigure(338);
    clf
    plot(obj.Results.yf, obj.Results.CFf.*obj.Results.cf,'x-')
    hold on
    plot(obj.Results.yWing,obj.Results.CFw*obj.Results.cw,'bo')
    yyaxis right
    plot(obj.Results.yf ,obj.Results.CFf,'x-')
    plot(obj.Results.yWing, obj.Results.CFw,'o')
    legend('C_fc fus','C_fc wing','C_f fus','C_f wing')
    plot([obj.Results.yf(end) obj.Results.yWing],[obj.Results.CFf(end) obj.Results.CFw],'k--')
    xlabel('Span [m]')
    ylabel('Skin friction coefficient C_f [-]')
    yyaxis left
    plot([obj.Results.yf(end) obj.Results.yWing],[obj.Results.CFf(end).*obj.Results.cf(end) obj.Results.CFw*obj.Results.cw],'k--')
    ylabel('C_fc [-]')
    yl = obj.Aircraft.Reference.Span/2;
    ax = gca;
    ax.XLim = [0 yl];
    cf = gcf;
    cf.Name = 'Skin friction drag distribution';
end


%% Horizontal tail and canard

% Get horizontal surfaces
HTails = obj.Aircraft.findPart('HorizontalTail',true);
Canards = obj.Aircraft.findPart('Canard',true);

HSurfaces = [HTails Canards];

CDf_htail = [];

if ~isempty(HTails)
    
    for i = 1:length(HSurfaces)
        LEsweep = HSurfaces{i}.SweepsLE;
        if Detail(2) && LEsweep(1) < maxSweep
            airfoil = HSurfaces{i}.Sections(2).Data;
            airfoil = airfoil.*(HSurfaces{i}.meanAeroChord/HSurfaces{i}.Sections(2).Chord);
            if strcmpi(HSurfaces{i}.Type,'HorizontalTail')
                airfoil(:,2) = -airfoil(:,2); % Invert analysis, because downforce
            end
            Re = Re_C*HSurfaces{i}.meanAeroChord;
            QCsweep = HSurfaces{i}.Sweeps(0.25);
            
            % Elevator hinge is a tripping point
            elevatorX_C = obj.Controller.getSetting('ElevatorChordCoeff');
            Trip = repmat(1-elevatorX_C,1,2);
            
            % Custom CL range for horizontal tail
            % (always downforce, so CL>0, CLh in cruise is rarely above 0.1)
            CLhtail = linspace(0,0.1,11);
            obj.Part = 'Horizontal Stabiliser';
            [Transition] = obj.getTransitionPoint(CLhtail,airfoil,Re,Mach,QCsweep,Turbulence,Trip);
        else
            Transition = TransitionSimple;
        end
        
        % Calculate drag
        [CDf_htail(:,i),SwetHtail(i)] = obj.horizontalTailDrag(HSurfaces{i},Transition,CL);
        name = removeSpaces(HSurfaces{i}.Name);
        Components.(name).CDf = CDf_htail(:,i);
        Components.(name).Transition = Transition;
    end
    
else
    CDf_htail = 0;
    SwetHtail = 0;
end


%% Vertical tail

% Get vertical surfaces
VSurfaces = obj.Aircraft.findPart('VerticalTail',true);

CDf_vtail = [];

if ~isempty(VSurfaces)
    
    for i = 1:length(VSurfaces)
        LEsweep = VSurfaces{i}.SweepsLE;
        if Detail(3) && LEsweep(1) < maxSweep
            airfoil = VSurfaces{i}.Sections(2).Data;
            airfoil = airfoil.*(VSurfaces{i}.meanAeroChord/VSurfaces{i}.Sections(2).Chord);
            Re = Re_C*VSurfaces{i}.meanAeroChord;
            QCsweep = VSurfaces{i}.Sweeps(0.25);
            
            % Rudder hinge is a tripping point
            rudderX_C = obj.Controller.getSetting('rudderChordCoeff');
            Trip = repmat(1-rudderX_C,1,2);
            
            % Flag to see CL input as angle-of-attack instead of CL
            runAlpha = true;
            CLvtail = 0; % Will be used as AoA
            
            obj.Part = 'Vertical Stabiliser';
            [Transition] = obj.getTransitionPoint(CLvtail,airfoil,Re,Mach,QCsweep,Turbulence,Trip,runAlpha);
        else
            Transition = TransitionSimple;
        end
        
        eqTail = VSurfaces{i}.equivalentWing;
        Tail.MAC = eqTail.MAC;
        Tail.sweepQC = eqTail.Sweep(0.25);
        Tail.surfaceArea = VSurfaces{i}.surfaceArea;
        
        % Get T/C ratio and max thickness X/C location
        for j = 1:length(VSurfaces{i}.SectionPositions)
            AirfoilShared = VSurfaces{i}.Sections(j).Shared;
            [tcRatios(j),idx] = max(AirfoilShared(:,4));
            maxThickness(j) = AirfoilShared(idx,1);
        end
        
        % Weighted average of TC ratios
        Tail.TcRatio = sum((tcRatios(1:end-1)+diff(tcRatios)./2).*diff(VSurfaces{i}.SectionPositions))/sum(diff(VSurfaces{i}.SectionPositions));
        Tail.maxThickness = sum((maxThickness(1:end-1)+diff(maxThickness)./2).*diff(VSurfaces{i}.SectionPositions))/sum(diff(VSurfaces{i}.SectionPositions));
        
        % Calculate drag
        [CDf_vtail(:,i),SwetVtail(i)] = obj.verticalTailDrag(obj,Tail,Transition,CL);
        name = removeSpaces(VSurfaces{i}.Name);
        Components.(name).CDf = CDf_vtail(:,i);
        Components.(name).Transition = Transition;
    end
    
else
    CDf_vtail = 0;
    SwetVtail = 0;
end

%% Engine drag

% Get engine objects
Engines = obj.Aircraft.findPart('Engine',true);

CD0_engine = [];

Transition = TransitionSimple;
for i = 1:length(Engines)
    
    % If set by settings, determine transition point if the engines have a
    % nacelle. Only the first engine is run, as any other engines are
    % identical in geometry.
    
    if Detail(4) && i==1 && ~isempty(Engines{i}.Nacelle)
        section = Engines{i}.Nacelle.Section;
        Re = Re_C*Engines{i}.Nacelle.Length;
        airfoil = section.Data;
        Sweep = 0;
        
        % No fixed tripping point
        Trip = [1 1];
        
        % Run for twist angle of the section, since it is the nacelle.
        runAlpha = true;
        alpha = section.Twist;
        
        obj.Part = 'Engine Nacelle';
        [Transition] = obj.getTransitionPoint(alpha,airfoil,Re,Mach,Sweep,Turbulence,Trip,runAlpha);
    end
    
    % Calculate drag
    [CD0_engine(:,i),SwetEng(i)] = obj.engineDrag(Engines{i},Transition);
    Components.(removeSpaces(Engines{i}.Name)).CD0 = CD0_engine(:,i);
end

%% Results
obj.Results.Components = Components;

Cd0_Wings = sum(CDf_wing,2);
Cd0_Fuselage = sum(CD0_fuselage,2) + sum(CDb_fuselage,2);
Cdi_Fuselage = sum(CDl_fuselage,2);
Cd_Fuselage = Cd0_Fuselage+Cdi_Fuselage;
Cd0_Htail = sum(CDf_htail,2);
Cd0_Vtail = sum(CDf_vtail,2);
Cd0_Nacelles = sum(CD0_engine,2);

CD0 = Cd0_Wings+Cd0_Fuselage+Cd0_Htail+Cd0_Vtail+Cd0_Nacelles; % Non-lift drag

% Unnacounted and miscellaneous drag
CD0_Misc = CD0.*(obj.Controller.getSetting('CD0_unaccounted')/100) ...
    + obj.Controller.getSetting('CD0increment_excrescences');

CD0 = CD0 + CD0_Misc;

obj.Results.CD0Misc = CD0_Misc;
obj.Results.CL = CL;
if length(CL) > 1
    obj.Results.CD0 = interp1(CL,CD0,0);
else
    obj.Results.CD0 = CD0;
end
obj.Results.TotalCD = CD0+Cdi_Fuselage; % Including fuselage lifting drag
obj.Part = '';

SwetTotal = sum([SwetWing SwetFus SwetVtail SwetHtail SwetEng]);
SwetFt = m2ft(SwetTotal,2);
Cf = obj.Results.CD0*obj.Aircraft.Reference.Area/SwetTotal;
obj.Results.SwetTotal = SwetTotal;
obj.Results.Cf = Cf;
%% Plot

if length(CL) > 1
    obj.Controller.getFigure(65);
    cdw0 = interp1(CL,CDf_wing,0);
    cdif0 = interp1(CL,Cdi_Fuselage,0);
    if CDf_vtail ~= 0
        cdv0 = sum(interp1(CL,CDf_vtail,0));
    else
        cdv0 = 0;
    end
    cd0misc = interp1(CL,CD0_Misc,0);
    x = fliplr([sum(cdw0) Cd0_Fuselage cdv0 Cd0_Nacelles cd0misc]); %sum cdw0 to account for multiple wings
    labels = fliplr({' Wing Cdf',' Fuselage Cdf',' VTail Cdf',' Nacelle Cdf','Misc'});
    text = strcat(arrayfun(@(y) num2str(round(y.*1e4)),x, 'UniformOutput',false)',labels');
    scale = 2/sum(x);
    h = pie(x.*scale);
    hText = findobj(h,'Type','text');
    oldExtents_cell = cell2mat(get(hText,'Extent'));
    for t = 1:length(hText)
        hText(t).String = text(t);
    end
    title(strcat('CD_0 = ',num2str(round(interp1(CL,CD0,0)*1e4)),' cts'))
    
    obj.Controller.getFigure(66);
    cdw0 = interp1(CL,CDf_wing,0);
    cdif0 = interp1(CL,Cdi_Fuselage,0);
    if CDf_vtail ~= 0
        cdv0 = sum(interp1(CL,CDf_vtail,0));
    else
        cdv0 = 0;
    end
    x = fliplr([sum(cdw0) Cd0_Fuselage cdv0 Cd0_Nacelles cd0misc].*obj.Aircraft.Reference.Area./(SwetTotal));%sum cdw0 to account for multiple wings
    labels = fliplr({' Wing Cdf',' Fuselage Cdf',' VTail Cdf',' Nacelle Cdf','Misc'});
    text = strcat(arrayfun(@(y) num2str(round(y.*1e4)),x, 'UniformOutput',false)',labels');
    scale = 2/sum(x);
    h = pie(x.*scale);
    hText = findobj(h,'Type','text');
    oldExtents_cell = cell2mat(get(hText,'Extent'));
    for t = 1:length(hText)
        hText(t).String = text(t);
    end
    title(strcat('C_f = ',num2str(round(Cf*1e4)),' cts'))

    h=obj.Controller.getFigure(23);
    clf
    set(h,'Name','Parasite Drag Estimation');
    hold on
    plot(Cd0_Wings,CL)
    plot(Cd0_Wings+Cd_Fuselage,CL)
    plot(Cd0_Wings+Cd_Fuselage+Cd0_Htail,CL)
    plot(Cd0_Wings+Cd_Fuselage+Cd0_Htail+Cd0_Vtail,CL)
    plot(Cd0_Wings+Cd_Fuselage+Cd0_Htail+Cd0_Vtail+Cd0_Nacelles,CL)
    legend('Main Wing','+ Fuselage','+ Htail/Canard','+ Vtail','+ Nacelles (total)','location','best');
    title('Skin-friction drag components')
    xlabel('C_{D_0}')
    ylabel('C_L')
    set(gca,'XLIM',[0 max(obj.Results.TotalCD*1.1)],'YLim',[CL(1) CL(end)]) % Limits of CL main wing
    plot(get(gca,'XLim'),[0 0],'k')
    hold off
    grid on
end

run@AnalysisModule(obj);
end

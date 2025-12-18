function [Input,airfoilList,controlList] = createInput(obj,AVLDir)
%CREATEINPUT Creates AVL input structure

%% Extract all information from the Initiator

% Get parts
Wings = obj.Aircraft.findPart('AllWings',true);
Fuselages = obj.Aircraft.findPart('Fuselage',true);
MainWings = obj.Aircraft.findPart('MainWing',true);

Engines = obj.Aircraft.findPart('Engine',true);
HTailPart = obj.Aircraft.findPart('HorizontalTail',true);
VTailParts = obj.Aircraft.findPart('VerticalTail',true);

%dummy part for equivalent horizontal tail of DUUC, to mimic CDi effect
DUUC = false;
if (strcmpi(Engines{1}.Type,'DuctedFan') && isempty(HTailPart) && isempty(VTailParts))
    
    geomHandle = obj.Controller.getModuleHandle('GeometryEstimation');
    equivalentHorizontal = geomHandle.equivalentDUUCHTail;
    
    %equivalentHorizontal = obj.Aircraft.findPart('HorizontalTail');     
    %cl alpha factor for avl, section, with respect to 2pi; derived from
    %datcom correction

    cruiseMach = 0;
    missions = obj.Aircraft.MissionRequirements.Mission;

    for idx = 1:length(missions)
        if missions{idx}.CruiseMach > cruiseMach
            cruiseMach = missions{idx}.CruiseMach;
        end
    end
    
    Duct            = Engines{1}.Nacelle;                                   % [-]       Duct object
    Revprop = getRevProperties(Duct);
    aspectRatio = (2*Duct.Diameter)^2/(2*Revprop.Sproj);

    beta = sqrt(1-cruiseMach^2);
    wingSweepHC = equivalentHorizontal.Sweeps(0.5);
    
    %CL alpha duuc, power on max, power on idle, power off
    CLa = [2.75 1.275 0.76];
    CLAF = 4*(pi^2)*sqrt(((aspectRatio^2)*(1+(tand(wingSweepHC)/beta)^2))./((((2*pi*aspectRatio./CLa)-2).^2)-4));
    DUUC = true;
    Wings = [Wings, {equivalentHorizontal}];
end


% Get settings
includeFuselage = obj.Controller.getSetting('AVLIncludeFuselage');
if isnan(includeFuselage)
    includeFuselage = true;
end
symmetricRun = obj.Controller.getSetting('AVLSymmetricRun');
if isnan(symmetricRun)
    symmetricRun = false;
end

if length(MainWings) > 1
    symmetricRun = false;
    obj.showMessage('Running asymmetric since multiple mainwings are detected');
end

trimControls = obj.Controller.getSetting('AVLTrimControls');
if isnan(trimControls)
    trimControls = {'elevator','aileron','rudder'};
end
flapslat = {'flap','slat'};
if ~iscell(trimControls)
    trimControls = {trimControls};
end
if symmetricRun
    trimControls = trimControls(~ismember(trimControls,{'aileron','rudder'}));
end

NcWing = obj.Controller.getSetting('AVLChordwisePanels');
NsWing = obj.Controller.getSetting('AVLSpanwisePanels');
NcFuselage = obj.Controller.getSetting('AVLFuselagePanels');
wingHingeLoc = obj.Controller.getSetting('AVLWingControlLocation');
flapHingeLoc = obj.Controller.getSetting('FlapXHinge');
slatHingeLoc = obj.Controller.getSetting('SlatXHinge');
fuseHingeLoc = obj.Controller.getSetting('AVLFuselageControlLocation');
canHingeLoc = obj.Controller.getSetting('AVLCanardControlLocation');
horTailHingeloc = obj.Controller.getSetting('AVLHTControlLocation');

% Explode boxwing into its components
idx = cellfun(@(P) isa(P,'BoxWing'), Wings);
BoxWings = Wings(idx);
Wings(idx) = [];
for i = 1:length(BoxWings)
    [~,~,~,Components] = BoxWings{i}.getGeometry;
    Wings = [Wings Components];
end

% Extract winglets
for i = 1:length(Wings)
    if isa(Wings{i},'Wing') && Wings{i}.Winglets
        Wings{i}.getGeometry;
          Wings = [Wings, {Wings{i}.Winglet(1)}];
    end
end

%% Testing Modifications 

if strcmp(obj.Aircraft.Type,'BlendedWingBody')
    [Input,airfoilList,controlList] = obj.AVLtestBWB(Wings,Fuselages,NcWing,NsWing);
    return
end


%%
% check which fuselage(s) do not need to be modeled
idx = [];
for i = 1:length(Fuselages)
    if (~Fuselages{i}.LiftingBody && ~includeFuselage) || isa(Fuselages{i},'MultiBubbleFuselage')
        idx = [idx i];
    end
end
Fuselages(idx) = [];

% remove wings outside and on the plane of symmetry when running a
% symmetric case
idx = [];
if symmetricRun
    for i = 1:length(Wings)
        if isa(Wings{i},'Wing') && Wings{i}.Position(2) <= 0 && ~Wings{i}.Symmetric
            idx = [idx i];
        end
    end
end
Wings(idx) = [];

% remove fuselage if it is no BWB
idx = [];
if symmetricRun && ~strcmp(obj.Aircraft.Type,'BlendedWingBody')
    Fuselages = {};
end

% combine parts
AllParts = [Wings Fuselages];
N = length(AllParts);

%% Find connecting parts to combined into one component

% setup connection matrix
connectingParts = false(N,N);
for i = 1:N
    for j = 1:N
        % skip self
        if i == j
            continue
        else
            if Geometry.intersect(AllParts{i},AllParts{j})% && ...
                    %all(abs(diff([AllParts{i}.Orientation;AllParts{j}.Orientation])) < 45)
                connectingParts(i,j) = true;
            end
        end
        
    end
end

% Assign component numbers to connected groups
part = 1;
group = 0;
components = zeros(1,N);
while ~all(components)
    connecting = findAllConnectedParts(part,connectingParts);
    group = group + 1;
    for i = 1:length(connecting)
        components(connecting(i)) = group;
    end
    part = part + 1;
end

MAC = obj.Aircraft.Reference.Chord;
Sref = obj.Aircraft.Reference.Area;
Span = obj.Aircraft.Reference.Span;

ClassIIResults = obj.Controller.getModuleResults('Class2WeightEstimation');
if isfield(obj.ModuleInput,'CG') && strcmpi(obj.ModuleInput.RunMode,'CG')
    CG = obj.ModuleInput.CG;
else
    CG  = ClassIIResults.TotalCGHarmonic; % total CG harmonic --> Is that a conservative assumption?
    % Note that modifying this has significant results on the
    % FuselageWeightEstimation module, so take that into account...
end

%% Create AVL input structure
Input = struct;
% Add general data
Input.Name = obj.Aircraft.Name;
Input.Mach = obj.Aircraft.Requirements.CruiseMach;
Input.Symmetry = [symmetricRun 0 0]; % Ysymm? ZSymm? ZSymPos
Input.Reference = [Sref MAC Span];
Input.GeoRef = CG;

airfoilList = {};
controlList = {};

% Create AVL input structure
i = 1;
while i <= N
    CurrentPart = AllParts{i};
    CurrentPart.ControlHinge = cell(1,length(CurrentPart.Controls)); % create the cells to which the controlhinge-location will be written
    switch class(CurrentPart)
        case {'Wing','Connector'}
            % Add general part data
            Input.Surface(i).Name = CurrentPart.Name;
            Input.Surface(i).Angle = CurrentPart.Orientation(2);
            Input.Surface(i).Component = components(i);
            if strcmpi(CurrentPart.Type,'Winglet')
                Input.Surface(i).Nchord = NcWing;
                Input.Surface(i).Nspan = ceil(NsWing/2);
            elseif strcmpi(CurrentPart.Type,'HorizontalTail')
                Input.Surface(i).Nchord = NcWing;
                Input.Surface(i).Nspan = ceil(NsWing*CurrentPart.Span/obj.Aircraft.Reference.Span);
            else % Main Wings & Vertical Tails
                Input.Surface(i).Nchord = NcWing;
                Input.Surface(i).Nspan = NsWing;
            end
            Input.Surface(i).Cspace = 1;
            Input.Surface(i).Sspace = 1;

            [X,Y,Z] = CurrentPart.outerPoints;
            chords = diff(X);
            
            controlGain = 1;
            
            % % % here, all the controls on the sections are defined%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
            % % % section is between two positions (j), control is defined
            % at section (and as j), so between two positions (j and j+1)
            % therefore, whenever control is placed, this is taken from
            % control j for position j and from control j-1 for next
            % position j... (see below to understand better)
            for j = 1:size(X,2) % number of columns of X, i.e. number of section coordinates. [j-1=#_of_sections] as part of this surface
                Input.Surface(i).Section(j).Position = [X(1,j) Y(1,j) Z(1,j)];
                Input.Surface(i).Section(j).Chord = chords(j);
                Input.Surface(i).Section(j).Ainc = CurrentPart.Twists(j);
                airfoil = CurrentPart.Sections(j);
                airfoilName = matlab.lang.makeValidName(airfoil.Name);
                if ~ismember(airfoilName,airfoilList)
                    obj.writeAirfoil(airfoil);
                    airfoilList = [airfoilList {airfoilName}]; % make sure the airfoil is part of the airfoilList
                end
                Input.Surface(i).Section(j).Afile = strcat(airfoilName,'.dat');
                c = 0;
                if strcmp(CurrentPart.Name,'Horizontal Stabiliser')
                     if DUUC
                        Input.Surface(i).Section(j).Claf  = CLAF(3);
                     end
                end
                if j < size(X,2) && ~isempty(CurrentPart.Controls) && ~isempty(CurrentPart.Controls{j}) && isempty(regexp(CurrentPart.Controls{j},'empty','match')) % place a control at the current position, if present and if not at final  of position [size(X,2)]
                    control = strsplit(CurrentPart.Controls{j});
                    for f = 1:length(control)
                        c = c + 1;
                        if ismember(control(f),trimControls) || ~isempty(regexp(control{f},'elevator\d','match')) || ismember(control(f), flapslat)% OR if control name is 'elevator..' with a number
                            if ~ismember(control(f),controlList)
                                controlList = [controlList control(f)];
                            end
                            Input.Surface(i).Section(j).Control(c).Name = control(f);
                            if strcmp(CurrentPart.Name,'FrontWing')
                                Input.Surface(i).Section(j).Control(c).Gain = -0.1;
                            else
                                Input.Surface(i).Section(j).Control(c).Gain = controlGain;
                            end
                            if ismember(CurrentPart.Type,{'MainWing','HalfWing'}) && strcmp(control(f), 'flap')
                                if flapHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) % check if hinge is placed behind the rear spar, should be
                                    Input.Surface(i).Section(j).Control(c).Xhinge = flapHingeLoc;
                                elseif flapHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember(CurrentPart.Type,{'MainWing','HalfWing'}) && strcmp(control(f), 'slat')
                                Input.Surface(1).Section(j).Control(c).Xhinge = slatHingeLoc;
                            elseif ismember(CurrentPart.Type,{'MainWing','HalfWing'}) % if control is put on a wing (fuselage is further below), then put at wingHingeLoc
                                if wingHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) % check if hinge is placed behind the rear spar, should be
                                    Input.Surface(i).Section(j).Control(c).Xhinge = wingHingeLoc;
                                elseif wingHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember(CurrentPart.Type,{'Canard'})
                                if canHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) || canHingeLoc == 0 % check if hinge is placed behind the rear spar, should be (or all moving surface)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = canHingeLoc;
                                elseif canHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember (CurrentPart.Type,{'HorizontalTail'})
                                if horTailHingeloc >= CurrentPart.Spars(end).ChordFractions(j) || horTailHingeloc == 0 % check if hinge is placed behind the rear spar, should be (or all moving surface)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = horTailHingeloc;
                                elseif horTailHingeloc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            else % if control is put on other surface than specified above then use the FULL surface to deflect
                                Input.Surface(i).Section(j).Control(c).Xhinge = 0;
                            end
                            if strcmpi(control(f),'aileron')
                                Input.Surface(i).Section(j).Control(c).SgnDup = -1; % if the control is an aileron, the duplicated surface should deflect opposite direction from original one
                            else
                                Input.Surface(i).Section(j).Control(c).SgnDup = 1;
                            end
                        end
                    end
                end
                if j > 1 && ~isempty(CurrentPart.Controls) && ~isempty(CurrentPart.Controls{j-1}) && isempty(regexp(CurrentPart.Controls{j-1},'empty','match')) && isfield(Input.Surface(i).Section(j),'Control')% if current position is not the first position and the previous position had a control, continue, creating the same control specifications as above for this 'section'
                    control = strsplit(CurrentPart.Controls{j-1});
                    for f = 1:length(control)
                        if ismember(control(f),trimControls) ||  ~isempty(regexp(control{f},'elevator\d','match')) || ismember(control(f), flapslat) % OR if control name is 'elevator..' with a number
                            c = c + 1;
                            if ~ismember(control(f),controlList)
                                controlList = [controlList {control(f)}];
                            end
                            Input.Surface(i).Section(j).Control(c).Name = control(f);
                            if strcmp(CurrentPart.Name,'FrontWing')
                                Input.Surface(i).Section(j).Control(c).Gain = -0.1;
                            else
                                Input.Surface(i).Section(j).Control(c).Gain = controlGain;
                            end
                            if ismember(CurrentPart.Type,{'MainWing','HalfWing'}) && strcmp(control(f), 'flap')
                                if flapHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) % check if hinge is placed behind the rear spar, should be
                                    Input.Surface(i).Section(j).Control(c).Xhinge = flapHingeLoc;
                                elseif flapHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember(CurrentPart.Type,{'MainWing','HalfWing'}) && strcmp(control(f), 'slat')
                                Input.Surface(1).Section(j).Control(c).Xhinge = slatHingeLoc;
                            elseif ismember(CurrentPart.Type,{'MainWing','HalfWing'}) % if control is put on a wing (fuselage is further below), then put at wingHingeLoc
                                if wingHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) % check if hinge is placed behind the rear spar, should be
                                    Input.Surface(i).Section(j).Control(c).Xhinge = wingHingeLoc;
                                elseif wingHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember(CurrentPart.Type,{'Canard'})
                                if canHingeLoc >= CurrentPart.Spars(end).ChordFractions(j) || canHingeLoc == 0 % check if hinge is placed behind the rear spar, should be (or all moving surface)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = canHingeLoc;
                                elseif canHingeLoc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            elseif ismember (CurrentPart.Type,{'HorizontalTail'})
                                if horTailHingeloc >= CurrentPart.Spars(end).ChordFractions(j) || horTailHingeloc == 0 % check if hinge is placed behind the rear spar, should be (or all moving surface)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = horTailHingeloc;
                                elseif horTailHingeloc < CurrentPart.Spars(end).ChordFractions(j)
                                    Input.Surface(i).Section(j).Control(c).Xhinge = CurrentPart.Spars(end).ChordFractions(j);
                                end
                            else % if control is put on canard, VT or HT, then use the FULL surface to deflect
                                Input.Surface(i).Section(j).Control(c).Xhinge = 0;
                            end
                            if strcmpi(control(f),'aileron')
                                Input.Surface(i).Section(j).Control(c).SgnDup = -1; % if the control is an aileron, the duplicated surface should deflect opposite direction from original one
                            else
                                Input.Surface(i).Section(j).Control(c).SgnDup = 1;
                            end
                        end
                    end
                end
                
            end
            if (strcmp(CurrentPart.Name,'FrontWing') || strcmp(CurrentPart.Name,'RearWing'))  && any(strcmpi(control(f),'elevator'))
                if strcmp(CurrentPart.Name,'FrontWing')
                    elevPosit = obj.Controller.getSetting('elevPositBWFW');
                else
                    elevPosit = obj.Controller.getSetting('elevPositBWRW');
                end
                SpanwiseLoc = [];
                for k = 1:length(Input.Surface(i).Section)
                    SpanwiseLoc = cat(1,SpanwiseLoc,(Input.Surface(i).Section(k).Position(2)-Input.Surface(i).Section(1).Position(2))/(Input.Surface(i).Section(2).Position(2)-Input.Surface(i).Section(1).Position(2)));                    
                end
                elevSection = [];
                elevPlaced = 0;
                for k = 1:2
                    for l = 1:length(SpanwiseLoc)
                        if abs(elevPosit(k)-SpanwiseLoc(l))<1e-3
                            elevSection = cat(1,elevSection,l);
                            elevPlaced = 1;
                        end
                    end
                    if elevPlaced == 0
                        SpanwiseLoc = cat(1,SpanwiseLoc,elevPosit(k));
                        Input.Surface(i).Section(length(Input.Surface(i).Section)+1).Control = Input.Surface(i).Section(1).Control;
                        elevSection = cat(1,elevSection,length(SpanwiseLoc));
                    end
                    elevPlaced = 0;
                end
                [SpanwiseLoc, idx ] = sort(SpanwiseLoc);
                Input.Surface(i).Section = Input.Surface(i).Section(idx);
                for k = 1:length(elevSection)
                    elevSection(k) = idx(elevSection(k));
                end
                for k = 1:length(Input.Surface(i).Section)
                    if isempty(Input.Surface(i).Section(k).Position)
                        Input.Surface(i).Section(k).Position(1) = interp1([SpanwiseLoc(k-1) SpanwiseLoc(k+1)],[Input.Surface(i).Section(k-1).Position(1),Input.Surface(i).Section(k+1).Position(1)],SpanwiseLoc(k),'Linear');
                        Input.Surface(i).Section(k).Position(2) = interp1([SpanwiseLoc(k-1) SpanwiseLoc(k+1)],[Input.Surface(i).Section(k-1).Position(2),Input.Surface(i).Section(k+1).Position(2)],SpanwiseLoc(k),'Linear');
                        Input.Surface(i).Section(k).Position(3) = interp1([SpanwiseLoc(k-1) SpanwiseLoc(k+1)],[Input.Surface(i).Section(k-1).Position(3),Input.Surface(i).Section(k+1).Position(3)],SpanwiseLoc(k),'Linear');
                        Input.Surface(i).Section(k).Chord = interp1([SpanwiseLoc(k-1) SpanwiseLoc(k+1)],[Input.Surface(i).Section(k-1).Chord,Input.Surface(i).Section(k+1).Chord],SpanwiseLoc(k),'Linear');
                        Input.Surface(i).Section(k).Ainc = interp1([SpanwiseLoc(k-1) SpanwiseLoc(k+1)],[Input.Surface(i).Section(k-1).Ainc,Input.Surface(i).Section(k+1).Ainc],SpanwiseLoc(k),'Linear');
                        if SpanwiseLoc(k+1)-SpanwiseLoc(k) > SpanwiseLoc(k)-SpanwiseLoc(k-1)
                            Input.Surface(i).Section(k).Afile = Input.Surface(i).Section(k-1).Afile;
                        else
                            Input.Surface(i).Section(k).Afile = Input.Surface(i).Section(k+1).Afile;
                        end
                    end
                    if any(k==elevSection)
                        Input.Surface(i).Section(k).Control = Input.Surface(i).Section(1).Control;
                    else
                        Input.Surface(i).Section(k).Control = [];
                    end
                end
            end
            
            if ~symmetricRun && (isa(CurrentPart,'Connector') || CurrentPart.Symmetric || CurrentPart.Mirror)
                if CurrentPart.Mirror
                    Input.Surface(i).Yduplicate = 0;
                else
                    Input.Surface(i).Yduplicate = CurrentPart.Position(2);
                end
            end
 
            
        case 'Fuselage'
            
            if CurrentPart.LiftingBody
                
                
                
                
                
            end
            
            if strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
                surfaceNames = {'top'};
            else
                surfaceNames = {'side'};
            end
            
            for j = 1:length(surfaceNames)
                [X,Y,Z] = CurrentPart.outerPoints(surfaceNames{j});
                idx = i + (j-1);
                if strcmp('top',surfaceNames{j})
                    Input.Surface(idx).Name = CurrentPart.Name;
                    
                    % Code generating the airfoil for the fuselage by
                    % adding camber to a N0012 airfoil
                    [Nose.X,Nose.Y,Nose.Z] = CurrentPart.Surface.Nose.getGeometry;
                    [Center.X,Center.Y,Center.Z] = CurrentPart.Surface.Nose.getGeometry;
                    [Aft.X,Aft.Y,Aft.Z] = CurrentPart.Surface.Aft.getGeometry;
                    
                    CenterX = [fliplr(Nose.X(1,1:end-1)) Center.X(1,1:end-1) Aft.X(1,:)]/CurrentPart.Length;
                    CenterZt = [fliplr(Nose.Z(1,1:end-1)) Center.Z(1,1:end-1) Aft.Z(1,:)]/CurrentPart.Length;
                    CenterZb = [fliplr(Nose.Z(end,1:end-1)) Center.Z(end,1:end-1) Aft.Z(end,:)]/CurrentPart.Length;
                    Center = [CenterX' CenterZt' CenterZb'];
                    [~,index] = unique(Center(:,1),'first');% Find duplicates
                    Center = Center(index,:);               % Remove duplucates
                    Center(:,1) = Center(:,1)-min(Center(:,1)); % set origin to zero
                    Center = Center/max(Center(:,1));       % scale to end of 1.0
                    CenterX = Center(:,1);
                    CenterZt= Center(:,2);
                    CenterZb= Center(:,3);
                    
                    Side = importdata('Data/AirfoilDB/N0012.dat'); % Side airfoil assumed to be symmetric
                    Side(:,1) = Side(:,1)-min(Side(:,1));   % set origin to zero
                    Side = Side/max(Side(:,1));             % scale to end of 1.0
                    [~,b] = min(Side(:,1));
                    SideXt = flipud(Side(1:b,1));
                    SideZt = flipud(Side(1:b,2));
                    SideXb = Side(b+1:end,1);
                    SideZb = Side(b+1:end,2);
                    
                    xi = sin(linspace(-pi/2,pi/2,50))/2+.5;
                    CenterZti = interp1(CenterX,CenterZt,xi);
                    CenterZbi = interp1(CenterX,CenterZb,xi);
                    SideZti = interp1(SideXt,SideZt,xi);
                    SideZbi = interp1(SideXb,SideZb,xi);
                    
                    eta = Y(1,:)./max(Y(1,:));
                    for k = 1:length(eta)
                        tempZt = CenterZti*(1-eta(k)) + SideZti * eta(k);
                        tempZb = CenterZbi*(1-eta(k)) + SideZbi * eta(k);
                        tempAirfoil = [fliplr(xi)' fliplr(tempZt)'; xi(2:end)' tempZb(2:end)'];
                        fid = fopen(strcat(AVLDir,obj.Data.FileId,'_',CurrentPart.Name,'-',num2str(k),'.dat'),'w');
                        fopen(fid);
                        fprintf(fid,'%2.5f    %2.5f    \n',tempAirfoil');
                        fclose(fid);
                    end
                    
                else
                    Input.Surface(idx).Name = strcat(CurrentPart.Name,surfaceNames{j});
                end
                Input.Surface(idx).Angle = CurrentPart.Orientation(2);
                Input.Surface(idx).Component = components(i);
                Input.Surface(idx).Nchord = NcFuselage;
                Input.Surface(idx).Cspace = 0;
                Input.Surface(idx).Nspan =  size(X,2);
                Input.Surface(idx).Sspace = 0;
                
                for k = 1:size(X,2);
                    Input.Surface(idx).Section(k).Position = [X(1,k) Y(1,k) Z(1,k)];
                    Input.Surface(idx).Section(k).Chord = diff(X(:,k));
                    Input.Surface(idx).Section(k).Ainc = 0;
                    if strcmp('side',surfaceNames{j})
                        Input.Surface(idx).Section(k).Afile = 'N0012.dat';
                        if ~ismember('N0012',airfoilList)
                            airfoilList = [airfoilList {'N0012'}]; % make sure the file is part of the airfoilList
                            obj.writeAirfoil(Airfoil(obj.Controller, 'N0012'));
                        end
                    else
                        Input.Surface(idx).Section(k).Afile = strcat(CurrentPart.Name, '-',num2str(k),'.dat');
                    end
                    if ~isempty(CurrentPart.Controls)
                        control = CurrentPart.Controls{1};
                        if ~ismember(control,controlList)
                            controlList = [controlList {control}];
                        end
                        Input.Surface(idx).Section(k).Control.Name = control;
                        Input.Surface(idx).Section(k).Control.Gain = 1;
                        Input.Surface(idx).Section(k).Control.Xhinge = fuseHingeLoc; % place the control at the fuslage at fuseHingeLoc (if a BWB)
                        CurrentPart.ControlHinge{j} = fuseHingeLoc;
                        if strcmpi(CurrentPart.Controls{1},'aileron')
                            Input.Surface(idx).Section(k).Control.SgnDup = -1;
                        else
                            Input.Surface(idx).Section(k).Control.SgnDup = 1;
                        end
                    end
                end
                
                if ~symmetricRun && ~strcmp('side',surfaceNames{j})
                    Input.Surface(idx).Yduplicate = CurrentPart.Position(2);
                end
            end
            i = i + 1;
            N = N + 1;
            
        otherwise % if the CurrrentPart is not a Wing, Connector or Fuselage, then this method does not know what to do with it
            obj.showMessage(['No method to create AVL input for: ' CurrentPart.Name]);
            continue
    end
    i = i + 1;
end

end

function [parts] = findAllConnectedParts(partNumber,connectionsMatrix,parts)

if nargin == 2
    parts = [];
end

parts = [parts partNumber];
connecting = find(connectionsMatrix(partNumber,:));

for i = 1:length(connecting)
    if ~ismember(connecting(i),parts)
        [additionalParts] = findAllConnectedParts(connecting(i),connectionsMatrix,parts);
        parts = [parts additionalParts];
    end
end
parts = unique(parts);

end
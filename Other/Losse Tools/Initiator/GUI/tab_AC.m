function [tab,S,L] = tab_AC(TabGroup)
% Defines the configuration of the aircraft main components.

tab = uitab(TabGroup,'Title','Aircraft configuration');
tab.Tag = 'Aircraft configuration definition tab';
tab.UserData = 2;
S = @SelectTab;
L = @LeaveTab;

    function AC = SelectTab()
        AC = getappdata(TabGroup,'AC');
        AC.axisHandle = ax;
        for i = 1:length(AC.Parts)
            AC.Parts{i}.reset
        end
        AC.Redraw
    end
	function LeaveTab()
        setappdata(TabGroup,'AC',AC)
    end

splitV = 0.15;
splitH = 0.5;
splitH2 = 0.77;

%% Fuselage options
Fuse = uibuttongroup(tab,'Title','Fuselage type','TitlePosition','CenterTop');
Fuse.Units = 'normalized';
Fuse.Position = [0.01 splitH splitV 1-splitH-0.02];
Fuse.SelectionChangeFcn = @FuseChange;

align_fuse = flip(linspace(0,0.75,3));

conventional = uicontrol(Fuse,'Style','radiobutton');
conventional.Units = 'normalized';
conventional.Position = [0.05 align_fuse(1) 1 1/4];
conventional.String = 'Conventional';
conventional.Tag = 'conventional';
conventional.TooltipString = 'Cylindrical fuselage';

straight_oval = copyobj(conventional,Fuse);
straight_oval.Position(2) = align_fuse(2);
straight_oval.String = 'Straight-oval';
straight_oval.Tag = 'straight_oval';
straight_oval.TooltipString = 'Fuselage including trapezoidal structure for 2 decks';

oval = copyobj(conventional,Fuse);
oval.Position(2) = align_fuse(3);
oval.String = 'Oval';
oval.Tag = 'oval';
oval.TooltipString = 'Blended- and hybrid-wing-body';

Fuse.SelectedObject = conventional; % Default option

%% Wing options
Wing = uibuttongroup(tab,'Title','Wing type','TitlePosition','CenterTop');
Wing.Units = 'normalized';
Wing.Position = [0.01 0.01 splitV splitH-0.02];
% Wing.SelectionChangeFcn = @WingChange;

align_wing = flip(linspace(0,0.75,3));

% Standard wing
standard = uicontrol(Wing,'Style','radiobutton');
standard.Units = 'normalized';
standard.Position = [0.05 align_wing(1) 1 1/4];
standard.String = 'Standard';
standard.Tag = 'standard';
standard.TooltipString = 'Conventional (un)swept wing';
standard.Callback = @standard_Callback;

WP = uicontrol(Wing,'Style','popupmenu');
WP.String = {'Low','Mid','High'};
WP.Units = 'normalized';
WP.TooltipString = 'Placement of the wing on the fuselage';
WP.Position(1:3) = [0.15 align_wing(1)-0.05 0.8];
WP.Callback = @WP_Callback;

% Prandtl-plane (box) wing
boxwing = copyobj(standard,Wing);
boxwing.Position(2) = align_wing(2);
boxwing.String = 'Box-wing';
boxwing.Tag = 'boxwing';
boxwing.TooltipString = 'Wing system used in the Prandtl plane concept';
boxwing.Callback = @boxwing_Callback;

% BWorder = uicontrol(Wing,'Style','popupmenu');
% BWorder.String = {'Upwards','Downwards'};
% BWorder.Units = 'normalized';
% BWorder.TooltipString = 'Configuration of the wings in a box-wing system';
% BWorder.Position(1:3) = [0.15 align_wing(2)-0.05 0.8];

BWcon = uicontrol(Wing,'Style','checkbox');
BWcon.String = 'Planar connector';
BWcon.Units = 'normalized';
BWcon.TooltipString = 'Use of a planar connector between both wings, instead of smooth spline';
BWcon.Position(1:3) = [0.15 align_wing(2)-0.05 0.8];
BWcon.Value = 1;

Wing.SelectedObject = standard; % Default option

% boxwing.Enable = 'off';
% BWorder.Enable = 'off';
BWcon.Enable = 'off';

%% Horizontal stability 

HS = uibuttongroup(tab,'Title','Horizontal stability','TitlePosition','CenterTop');
HS.Units = 'normalized';
HS.Position = [splitV+0.02 splitH2 splitV 1-splitH2-0.02];

Htail = uicontrol(HS,'Style','checkbox');
Htail.Units = 'normalized';
Htail.Position = [0.05 0.6 0.9 0.25];
Htail.String = 'Use empennage';
Htail.TooltipString = 'Utilize a horizontal tail for longitudinal stability';
Htail.Value = 1;
Htail.Callback = @Htail_Callback;

Canard = uicontrol(HS,'Style','checkbox');
Canard.Units = 'normalized';
Canard.Position = [0.05 0.2 0.9 0.25];
Canard.String = 'Use canard';
Canard.TooltipString = 'Utilize a canard for longitudinal stability';
Canard.Callback = @Canard_Callback;

%% Vertical stability

VS = uibuttongroup(tab,'Title','Vertical stability','TitlePosition','CenterTop');
VS.Units = 'normalized';
VS.Position = [splitV+0.02 splitH splitV splitH2-splitH-0.02];

Winglet = uicontrol(VS,'Style','checkbox');
Winglet.Units = 'normalized';
Winglet.Position = [0.05 0.65 0.9 0.25];
Winglet.String = 'Use winglets**';
Winglet.TooltipString = 'Utilize winglets for directional stability';
Winglet.Callback = @Winglet_Callback;

VtailText = uicontrol(VS,'Style','text');
VtailText.Units = 'normalized';
VtailText.Position = [0 0.25 0.9 0.25];
VtailText.String = 'Number of vertical fins:';

Vtail = uicontrol(VS,'Style','popupmenu');
Vtail.String = {0,1,2,3};
Vtail.Units = 'normalized';
Vtail.TooltipString = 'Number of surfaces used for directional stability';
Vtail.Position = [0.05 0.05 0.85 0.25];
Vtail.Value = 2; % Set to string item 2, (=1 fin)
Vtail.Callback = @Vtail_Callback;

%% Empennage options

Emp = uibuttongroup(tab,'Title','Empennage types','TitlePosition','CenterTop');
Emp.Units = 'normalized';
Emp.Position = [splitV+0.02 0.01 splitV splitH-0.02];
% Emp.SelectionChangeFcn = @changeEmp_Callback;

Toggle = uicontrol(Emp,'Style','Togglebutton');
Toggle.Position(3:4) = [120 45];
Toggle.Units = 'normalized';
Toggle.Visible = 'off';


%% Configuration plot

% Create figure
ax = axes('Parent',tab,'Units','Normalized');
ax.Position = [0.3 0 0.7 1];
axis off
ax.Clipping = 'off';
ax.XTick = [];
ax.YTick = [];
ax.ZTick = [];
hold on
axis equal
view(-45,30);

%% Initialize tab

% Create objects
Base = SimpleGeometry('Origin');
F = SimpleFuselage(Fuse.SelectedObject.Tag,'Fuselage',Base);
F = sizeFuselage(F);
W = SimpleWing(Wing.SelectedObject.Tag,'Wing',F);
W.Placement = WP.Value-2;

AC = SimpleAircraft(ax);
AC.addPart(F)
AC.addPart(W)

% Make empennage buttons
EmpButtons

% Determine empennage type and build it
[H,V] = makeEmpennage(Emp.SelectedObject.UserData);

% Initialize plot
AC.Redraw

% Global variables
C = []; % Canard
Wl = []; % Winglet

% Finish building the tab
LeaveTab();

%% Callback functions

    function FuseChange(source, eventdata)
        % Force standard wing for oval fuselages
        if strcmpi(eventdata.NewValue.String,'Oval')
            Wing.SelectedObject = standard;
            standard_Callback
        end
        % Apply new type
        F.Type = eventdata.NewValue.Tag;
        
        F = sizeFuselage(F);
                    
        % Renew plots
        F.reset
        AC.Redraw
    end

    function F = sizeFuselage(F)
        % Set main dimensions
        switch F.Type
            case 'conventional'
                F.Length = 50;
                F.Height = 3;
                F.Width = 3;
            case 'straight_oval'
                F.Length = 50;
                F.Height = 4.5;
                F.Width = 3;      
            case 'oval'
                F.Length = 35;
                F.Height = 2.5;
                F.Width = 8;
        end
        % Locations for engine (columns: 1=outside, 2=on surface)
        F.EnginePlacement = SimpleEnginePlacement();
        F.EnginePlacement.Radial = true;
        t = linspace(0,360,F.N+1)';
        F.EnginePlacement.X = 0.75*F.Length*ones(F.N+1,3);
        F.EnginePlacement.Radius = (F.Height*cosd(t).^2+F.Width*sind(t).^2)*[1 1 1]...
                                    + repmat([0 0 1.5],F.N+1,1);
        F.EnginePlacement.Theta = t*[1 1 1];
    end

    function standard_Callback(source,eventdata)
        % Delete old wing
        AC.removePart(W)
        % Turn on placement, empennage & winglet
        WP.Enable = 'on';
        Htail.Enable = 'on';
        Htail.Value = 1;
        EmpButtons
        Winglet.Enable = 'on';
        
        % Create standard wing
        W = SimpleWing('standard','Wing',F);
        % Define placement
        W.Placement = WP.Value-2;
        W.xFraction = SetxFraction(Htail,Canard,boxwing);
        % Add wing to AC
        AC.addPart(W)
        AC.Redraw
    end
    function WP_Callback(source,eventdata)
        % Change height of the main wing
        W.Placement = source.Value-2;
        W.reset
        AC.Redraw
    end
    function boxwing_Callback(source,eventdata)
        % Force non-oval fuselage type, closest being straight-oval
        if strcmpi(Fuse.SelectedObject.String,'Oval')
            Fuse.SelectedObject = straight_oval;
            F.Type = Fuse.SelectedObject.Tag;
            F.reset
        end
        AC.removePart(W)
        
        % Turn of placement, empennage & winglet
        WP.Enable = 'off';
        
        Htail.Value = 0;
        Htail.Enable = 'off';
        
        Winglet.Value = 0;
        Winglet_Callback(Winglet)
        Winglet.Enable = 'off';
        
        % Update tail option, build tail and build Boxwing:
        EmpButtons
        AC.Redraw
    end
    function BuildBoxwing
        % Define box-wing system
        W(1) = SimpleWing('boxwing','Front Wing',F); % Front wing
        W(1).Sweep = 32;
        W(1).xFraction = SetxFraction(Htail,Canard,boxwing);
        if Vtail.Value-1 == 0 % No vertical tail
            W(2) = SimpleWing('boxwing','Rear Wing',F); % Rear wing
            W(2).xFraction = 0.9;
        else
            if length(V)>1
            	Vparent = V(1);
            else
                Vparent = V;
            end
            W(2) = SimpleWing('boxwing','Rear Wing',Vparent); % Rear wing
            W(2).spanFraction = 1.1;
        end
        W(2).Sweep = -27;
        W(1).Placement = -1;
        W(2).Placement = 1;
        W(3) = SimpleWing('connector','Connector',{W(1),W(2)}); % Connector
        W(3).Dihedral = 0;

        % Add boxwing to the AC and plot
        AC.addPart(W)
    end

    function Htail_Callback(source,eventdata)
        % Modify empennage options
        EmpButtons
        % Place main wing and redraw
        W(1).xFraction = SetxFraction(source,Canard,boxwing);
        W(1).reset
        AC.Redraw
    end
    function Canard_Callback(source,eventdata)
        % Build canard
        if source.Value
            C = SimpleWing('canard','Canard',F);
            AC.addPart(C)
        else
            AC.removePart(C)
        end
        % Place main wing
        W(1).xFraction = SetxFraction(Htail,source,boxwing);
        W(1).reset
        % Redraw wing and canard
        AC.Redraw
    end
    function x = SetxFraction(Htail,Canard,boxwing)
        % Set main wing based on existence of the canard and htail
        % - canard movex wing backwards
        % - having a tail makes this movement less
        % - boxwing turns of movement from canard
        x = 0.35+((1-boxwing.Value)*Canard.Value*0.1)*(2-Htail.Value) ...
            - boxwing.Value*0.1;
    end

    function Winglet_Callback(source,eventdata)
        % Create winglet
        if source.Value
            Wl = SimpleWing('winglet','Winglet',W(1));
            AC.addPart(Wl)
        else
            AC.removePart(Wl)
        end
        % Redraw
        AC.Redraw
    end
    function Vtail_Callback(source,eventdata)
        % Modify empennage options and build first option
        EmpButtons
    end

    function chooseEmp_Callback(source,eventdata)
        % If a boxwing is build, the rear tail will be deleted.
        % Pre-emptively remove the boxwing system.
        if boxwing.Value
            AC.removePart(W)
        end
        
        % Remove previous empennage parts attached to the fuselage
        % (children are removed automatically)
        FuseChildren = cellfun(@(p) isa(p.Parent,'SimpleFuselage'),AC.Parts);
        for p = flip(AC.Parts(FuseChildren))
            if ismember(p{:}.Type,{'horizontal','vertical','ring-tail','DUUC'})
                AC.removePart(p{:})
            end
        end
        
        % Determine new type and construct empennage
        Type = source.UserData;
        [H,V] = makeEmpennage(Type);
        
        % Add new empennage to AC
        if ~isempty(H)
            AC.addPart(H)
        end
        if ~isempty(V)
            AC.addPart(V)
        end
        
        if boxwing.Value
            BuildBoxwing
        end

        % Redraw
        AC.Redraw
    end

    function EmpButtons
        % Remove old buttons
        if length(Emp.Children)>1
            delete(Emp.Children(1:end-1))
        end

        % Generate feasible options
        [Names,Feasible] = checkEmpennage(Htail.Value,Vtail.Value-1);
        
        % Create buttons
        if ~isempty(Names)
            N = length(Names);
            % Distribution of buttons
            Locations = [0.7 0.5 0.3 0.1];
            distribution = Locations(1:N);
%             distribution = flip((1/(N+1)):(1/(N+1)):(1-1/(N+1)))-0.1;

            % Construct buttons
            for i = 1:length(Names)
                Buttons(i) = copyobj(Toggle,Emp);
                Buttons(i).Position(1:2) = [0.05 distribution(i)];
                Buttons(i).String = Names{i};
                Buttons(i).UserData = Feasible(i);
                Buttons(i).Visible = 'on';
                Buttons(i).Callback = @chooseEmp_Callback;
            end
            Emp.SelectedObject = Buttons(1);
        end
        
        % Callback for the new button that is selected
        chooseEmp_Callback(Buttons(1));
    end

    function [H,V] = makeEmpennage(Type)
        % This function designs the empennage given the list of options.
        
        % Some Types do not produce conventional surfaces
        switch Type
            case 11 % DUUC
                H = SimpleRingwing('DUUC','DUUC',F);
                V = SimpleProp('propeller','Prop',H); % Propeller is hiding as a tail! :D
                return
            case 12 % Nothing
                H = [];
                V = [];
                return
        end
        
        % Determine whether to construct the horizontal tail (1) before the
        % vertical tail (2), by defining the 'order'.
        if ismember(Type,[4 5 7]) % Types are Cruciform, T-tail and Pi-tail
            order = [0 1];
        else 
            order = [1 0];
        end
        
        % Default parents
        Hparent = F;
        Vparent = F;
        
        % This loop forces the correct 'order'
        for o = order
            if Htail.Value && o
                H = SimpleWing('horizontal','Horizontal tail',Hparent);
            end
            if Vtail.Value-1>0 && ~o && ...
                  Type~=6 % V-tail only has H-tail with large dihedral
              
                % Exception for H-tail
                if Type==9
                    Vparent = H;
                end
                V = SimpleWing('vertical','Vertical tail',Vparent);
                
                % If V-tail is constructed first, its the parent of the Htail
                Hparent = V;
                
                if Vtail.Value-1 == 2 % (i.e. Pi-, Twin- or H-tail)
                    V.Mirror = true;
                elseif Vtail.Value-1 == 3 % (i.e. Tri-tail)
                    if Htail.Value
                        V(2) = SimpleWing('vertical','Vertical tail',H);
                    else
                        V(2) = SimpleWing('vertical','Vertical tail',F);
                    end
                    V(2).Mirror = true;
                end
            end
        end
        
        % Default sizes
        if exist('H','var')
            H.Span = 20;
            H.AspectRatio = 6;
            H.Sweep = 35;
            H.Taper = 0.3;
        end
        if exist('V','var')
            V(1).Span = 8;
            V(1).AspectRatio = 4;
            V(1).Sweep = 40;
            V(1).Taper = 0.25;
        end
        
        % Detailed definition based on specific cases
        switch Type
            case 1 % Horizontal only
                V = [];
            case 2 % Vertical only
                H = [];
            case 3 % Conventional
                % Nothing
            case 4 % Cruciform
                H.spanFraction = 0.5;
                V.Taper = 0.5;
            case 5 % T-tail
                H.spanFraction = 1;
                V.Span = 6;
                V.AspectRatio = 3;
                V.Taper = 0.7;
                H.Croot = V.Ctip*1.2;
            case 6 % V-tail
                H.Dihedral = 40;
                H.Span = 15;
                V = [];
            case 7 % Pi-tail
                H.spanFraction = 1;
                V.Span = 6;
                V.AspectRatio = 3;
                V.Taper = 0.7;
                V.spanFraction = 0.4;
                V.Orientation(1) = 80;
            case 8 % Twin-tail
                if ~Htail.Value
                    H = [];
                end
                V.Span = 6;
                V.spanFraction = 0.4;
                V.Orientation(1) = 75;
            case 9 % H-tail
                H.Span = 16;
                H.AspectRatio = 4;
                H.Taper = 0.5;
                V.spanFraction = 1;
                V.Span = 5;
                V.AspectRatio = 4;
                V.Croot = H.Ctip*1.2;
            case 10 % Tri-tail
                if Htail.Value
                    H.Taper = 0.8;
                    H.Span = 16;
                    H.AspectRatio = 4;
                else
                    H=[];
                end
                V(1).Span = 6;
                V(2).Span = 6;
                V(2).AspectRatio = 4;
                V(2).Sweep = 40;
                V(2).Taper = 0.25;
                if Htail.Value
                    V(2).Croot = H.Ctip;
                else
                    V(2).spanFraction = 0.5;
                    V(2).Orientation(1) = 80;
                end
        end
    end

end

function [Names,Feasible,Options] = checkEmpennage(Htail,Nr)
% Determine the feasible empennage options given the two settings;
% Htail: Whether the horizontal tail is used.
% Nr: Number of vertical surfaces.
% Returns list of feasile concepts:
% 1 - Horizontal tail only
% 2 - Vertical tail only
% 3 - Conventional
% 4 - Cruciform
% 5 - T-tail
% 6 - V-tail
% 7 - Pi-tail
% 8 - Twin-tail
% 9 - H-tail
% 10 - Tri-tail
% 11 - DUUC
% 12 - None

Options = {'Horizontal tail only','Vertical tail only','Conventional',...
            'Cruciform','T-tail','V-tail','Pi-tail','Twin-tail','H-tail', ...
            'Tri-tail','DUUC','None'};

if Htail
    switch Nr
        case 0
            Feasible = [1 11];
        case 1
            Feasible = [3 4 5];
        case 2
            Feasible = [6 7 8 9];
        case 3
            Feasible = 10;
    end
else
    switch Nr
        case 0
            Feasible = [12 11];
        case 1
            Feasible = 2;
        case 2
            Feasible = 8;
        case 3
            Feasible = 10;
    end
end

Names = Options(Feasible);

end

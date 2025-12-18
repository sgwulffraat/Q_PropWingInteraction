function [tab,S,L] = tab_PC(TabGroup)
% Define propulsive configuration

tab = uitab(TabGroup,'Title','Propulsion configuration');
% tab.BackgroundColor = [1 1 1];
tab.Tag = 'Propulsion definition tab';
tab.UserData = 3;
S = @SelectTab;
L = @LeaveTab;

    function AC = SelectTab()
        AC = getappdata(TabGroup,'AC');
        AC.axisHandle = ax;
        for i = 1:length(AC.Parts)
            AC.Parts{i}.reset
        end
        AC.Redraw
        if exist('parent','var')
            parent.String = feasibleParents(AC);
            parent.Value = 1;
        end
        if exist('E','var')
            countEngines;
        end
    end
	function LeaveTab()
        setappdata(TabGroup,'AC',AC);
    end
    
splitV = 0.4;

%% Propulsion plots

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
view(-90,0);

% Load aircraft
AC = SelectTab();

%% Define box

DE = uibuttongroup(tab,'Title','Define selected engine','TitlePosition','CenterTop');
DE.Units = 'normalized';
DE.Position = [0.01 splitV 0.2 1-splitV-0.02];

nChecks = 11;
distribution = flip(linspace(0.05,0.87,nChecks));

nameText = uicontrol(DE,'Style','text');
nameText.String = 'Name:';
nameText.Units = 'normalized';
nameText.Position = [0 distribution(1) 0.3 1/(nChecks+2)];

name = uicontrol(DE,'Style','Edit');
name.String = 'Turbofan_1';
name.Tag = 'Name';
name.Units = 'normalized';
name.Position = [0.3 distribution(1)-0.03 0.65 0.15];
name.Units = 'pixels';
name.Position(4) = 18;
name.Callback = @name_Callback;

parentText = uicontrol(DE,'Style','text');
parentText.String = 'Parent:';
parentText.Units = 'normalized';
parentText.Position = [0 distribution(2) 0.3 1/(nChecks+2)];

parent = uicontrol(DE,'Style','popupmenu');
parent.String = feasibleParents(AC);
parent.Units = 'normalized';
parent.TooltipString = 'Attachment of propulsion unit';
parent.Position = [0.3 distribution(2)+0.02 0.65 1/(nChecks+2)];
parent.Value = 1;
parent.Callback = @parent_Callback;

Checkbox = uicontrol(DE,'Style','checkbox');
Checkbox.Units = 'normalized';
Checkbox.Position = [0.05 0 0.9 1/(nChecks+2)];

distr = copyobj(Checkbox,DE);
distr.Position(2) = distribution(3);
distr.String = 'Distributed';
distr.Tag = 'Distributed';
distr.TooltipString = 'Create a distributed group of a number of identical propulsors, instead of a single unit';
distr.Callback = @toggle_Callback;

turbine = copyobj(Checkbox,DE);
turbine.Position(2) = distribution(4);
turbine.String = 'Turbine';
turbine.Tag = 'Turbine';
turbine.Value = true;
turbine.TooltipString = 'Include a turbine core';
turbine.Callback = @toggle_Callback;

electric = copyobj(Checkbox,DE);
electric.Position(2) = distribution(5);
electric.String = 'Electric motor/generator';
electric.Tag = 'Electric';
electric.TooltipString = 'Include an electric motor or generator';
electric.Callback = @toggle_Callback;

prop = copyobj(Checkbox,DE);
prop.Position(2) = distribution(6);
prop.String = 'Propulsor';
prop.Tag = 'Propulsor';
prop.Value = true;
prop.TooltipString = 'Include a propulsor, such as a fan or propeller';
prop.Callback = @propulsor_Callback;

    duct = copyobj(Checkbox,DE);
    duct.Position(1:2) = [0.15 distribution(7)+0.01];
    duct.String = 'Ducted';
    duct.Tag = 'Ducted';
    duct.Enable = 'on';
    duct.Value = true;
    duct.TooltipString = 'Include a duct for the propulsor, such as a nacelle';
    duct.Callback = @toggle_Callback;

mirror = copyobj(Checkbox,DE);
mirror.Position(2) = distribution(8);
mirror.String = 'Mirror';
mirror.Tag = 'Mirror';
mirror.Value = true;
mirror.TooltipString = 'Create a copy of the engine mirrored across the symmetry plane';
mirror.Callback = @mirror_Callback;

    starboard = copyobj(Checkbox,DE);
    starboard.Position(1:2) = [0.15 distribution(9)+0.01];
    starboard.String = 'Starboard';
    starboard.Tag = 'Starboard';
    starboard.Value = true;
    starboard.TooltipString = 'Place on right side of the aircraft';
    starboard.Enable = 'off';
    starboard.Callback = @toggle_Callback;

    corotate = copyobj(Checkbox,DE);
    corotate.Position(1:2) = [0.15 distribution(10)+0.01];
    corotate.String = 'Co-rotating';
    corotate.Tag = 'Corotate';
    corotate.Value = true;
    corotate.TooltipString = 'Mirror copy will be a co-rotating instead of a counter-rotating engine';
    corotate.Enable = 'off';
    corotate.Callback = @toggle_Callback;

add = uicontrol(DE,'Style','pushbutton');
add.Units = 'normalized';
add.Position = [0.05 distribution(end)-0.02 0.9 0.1];
add.String = 'Add engine';
add.FontSize = 10;
add.FontWeight = 'bold';
add.TooltipString = 'Construct an engine, or make copy of selected engine';
add.Callback = @AddEngine_Callback;

delete(Checkbox)

%% Engine list

EL = uibuttongroup(tab,'Title','Engine list','TitlePosition','CenterTop');
EL.Units = 'normalized';
EL.Position = [0.01 0.01 0.2 splitV-0.02];

deleteEngine = uicontrol(EL,'Style','pushbutton');
deleteEngine.Units = 'normalized';
deleteEngine.Position = [0.05 0.82 0.9 0.15];
deleteEngine.String = 'Delete engine';
deleteEngine.FontSize = 10;
deleteEngine.FontWeight = 'bold';
deleteEngine.TooltipString = 'Deletes the currently selected engine(s)';
deleteEngine.Callback = @DeleteEngine_Callback;

List = uicontrol(EL,'Style','listbox');
List.Units = 'normalized';
List.Position = [0.05 0.02 0.9 0.78];
List.Enable = 'off';
List.Callback = @LoadEngine_Callback;

%% Initialize Tab

NumEngines = 0; % Current number of engines
E = SimpleEngine.empty; % List of the engines

% Create first engine
AddEngine_Callback;

warning('Shift offset interactively')
warning('Change side of wing interactively')

LeaveTab()

%% Slider

etaS = uicontrol(tab,'Style','slider');
etaS.Units = 'normalized';
etaS.Tag = 'eta';
etaS.Position = [0.22 0.1 0.02 0.8];
etaS.Value = E(1).eta;
etaS.Callback = @slider_Callback;
etaS.Max = 0.45;
etaS.Min = 0.05;

chordS = copyobj(etaS,tab);
chordS.Position(1) = 0.25;
chordS.Tag = 'Chord';
chordS.Max = 6;
chordS.Value = E(1).Chord;
chordS.Min = 1;
chordS.Callback = @slider_Callback;

diamS = copyobj(etaS,tab);
diamS.Position(1) = 0.28;
diamS.Tag = 'Diameter';
diamS.Max = 6;
diamS.Value = E(1).Diameter;
diamS.Min = 1;
diamS.Callback = @slider_Callback;

%% Callbacks

    function name_Callback(source,eventdata)
        % Change name of the selected engine.
        engine = E(List.Value);
        engine.Name = source.String;
        List.String{List.Value} = source.String;
    end

    function parents = feasibleParents(AC)
        % Remove engines and props from list of feasible parent parts
        parents = {};
        for i = 1:length(AC.Parts)
            if ~isa(AC.Parts{i},'SimpleEngine') && ~isa(AC.Parts{i},'SimpleProp')
                parents{end+1} = AC.Parts{i}.Name;
            end
        end
    end
    function part = getParent
        % Use the parent drop-down string to select the parent part itself.
        % (Does not always coincide with the index, as engines and props 
        % are excluded as parent parts)
        partString = parent.String{parent.Value};
        for i = 1:length(AC.Parts)
            if strcmp(AC.Parts{i}.Name,partString)
                part = AC.Parts{i};
            end
        end
    end
    function parent_Callback(source,eventdata)
        % Change parent of the selected engine
        % No engines exist
        if isempty(List.String)
            return
        end
        % Selecting the same parent
        if getParent == E(List.Value).Parent
            return
        end
        
        % Change parent by making a new engine from scratch. Change name of
        % the 'old' engine to prevent duplicates.
        oldValue = List.Value;
        List.String{oldValue} = '<being removed>';
        E(oldValue).Name = '<being removed>';
        AddEngine_Callback
        List.Value = oldValue;
        DeleteEngine_Callback
    end

    function toggle_Callback(source,eventdata)
        % Get engine from list
        if isempty(List.String)
            return
        elseif ~feasibleEngine
            source.Value = ~source.Value;
            warning('Changing this checkbox makes the engine infeasible!')
            return
        end
        engine = E(List.Value);
        % Change a property (=source.Tag) of the engine to its new Value
        engine.(source.Tag) = source.Value;
        % Resize engine according to all current checkbox settings
        engine = sizeEngine(engine);
        % Reset engine and redraw
        engine.reset
        AC.Redraw
    end
    function bool = feasibleEngine
        % Some combinations of checkboxes are prohibited (ie useless)
        bool = true;
        if ~turbine.Value && ~electric.Value
            bool = false;
        end
    end

    function propulsor_Callback(source,eventdata)
        if source.Value
            duct.Enable = 'on';
        else
            duct.Enable = 'off';
            duct.Value = false;
            toggle_Callback(duct)
        end
        toggle_Callback(source)
    end

    function mirror_Callback(source,eventdata)
        if source.Value
            starboard.Enable = 'off';
            starboard.Value = true;
            toggle_Callback(starboard)
%             corotate.Enable = 'on';
        else
            starboard.Enable = 'on';
%             corotate.Enable = 'off';
        end
        toggle_Callback(source)
    end

    function slider_Callback(source,eventdata)
        engine = E(List.Value);
        engine.(source.Tag) = source.Value;
        engine.reset
        AC.Redraw
    end

    function countEngines
        % Check if engines in the AC match the E-list
        NE = length(E);
        checkList = false(1,NE);
        for i = 1:NE
            for j = 1:length(AC.Parts)
                if E(i)==AC.Parts{j}
                    checkList(i) = true;
                end
            end
        end
        % Remove any non-found engines, back to front
        for i = flip(1:NE)
            if ~checkList(i)
                List.Value = i; % Indicates engine to be deleted
                DeleteEngine_Callback
            end
        end
    end

    function AddEngine_Callback(source,eventdata)
        % Check for name duplicates
        if ismember(name.String,List.String)
            name.String = [name.String '_copy'];
        end
        % Create engine object
        types = SimpleEngine.Types;
        engine = SimpleEngine(types{1+distr.Value},name.String,getParent);
        engine.Distributed = distr.Value;
        engine.Turbine = turbine.Value;
        engine.Electric = electric.Value;
        engine.Propulsor = prop.Value;
        engine.Ducted = duct.Value;
        engine.Mirror = mirror.Value;
        engine.Starboard = starboard.Value;
        engine.CoRotate = corotate.Value;
        
        % Apply some design rules
        engine = sizeEngine(engine);
            
        % Add engine to the engine array
        E(end+1) = engine;
        NumEngines = NumEngines+1;
        % Add engine to AC
        AC.addPart(engine)
        AC.Redraw
        % Add engine to the listbox
        List.String{end+1} = name.String;
        List.Value = length(List.String);
        % Turn buttons on
        List.Enable = 'on';
        deleteEngine.Enable = 'on';
    end

    function engine = sizeEngine(engine)
        % Sizing routine of the engine
        
        % Remove propulsor
        if ~isempty(engine.Children)
            AC.removePart(engine.Children{1})
        end
        
        % Set color
        if engine.Electric
            engine.Color = [0 0.5 0]; % Dark green
        else
            % engine.Color = [1 1 1]; % White
            engine.Color = [0.6 0.2 0]; % Brown
        end
        
        % Placement
        if isa(engine.Parent,'SimpleWing')
            % Parent is a wing
            if ~engine.Ducted || strcmpi(engine.Parent.Type,'vertical')
                engine.side = 0; % Prop, so in wing, or in VT
            else
                engine.side = -1; % Fan, so below wing
            end
        else % Parent is fuselage
            engine.side = 1;
        end
            
        if engine.Distributed
            % Distributed shows no Propulsor, Nacelle or Centerbody
            engine.side = 0;
            engine.Diameter = 2;
            engine.Chord = 1.5;
            engine.eta = 0.8;
        else
            
            % Distinquish between fan (with nacelle) and prop
            if engine.Propulsor;
                if engine.Ducted % Fan
                    P = SimpleProp('fan','Propulsor',engine);
                    P.Nblades = 24;
                    engine.Diameter = 3;
                    engine.Chord = 4;
                else % Prop
                    P = SimpleProp('propeller','Propulsor',engine);
                    P.Nblades = 6;
                    engine.Diameter = 5;
                    engine.Chord = 6;
                end
                AC.addPart(P)
                P.Mirror = engine.Mirror;
                P.Starboard = engine.Starboard; % Not necessary
            end
        end
    end

    function DeleteEngine_Callback(source,eventdata)
        % Identify remaining engines from the listbox
        remove = 1:length(List.String) == List.Value;
        % Remove engine from AC
        AC.removePart(E(remove))
        AC.Redraw
        % Remove engine from list (empty handle now)
        E = E(~remove);
        NumEngines = NumEngines-1;
        % Show remaining engines in listbox
        List.Value = 1; % in case string becomes empty
        List.String = List.String(~remove);
        % Reset Selected engine to prevent non-existance errors
        List.Value = max(length(List.String),1);
        % If no engines remain, turn buttons off
        if isempty(List.String)
            List.Enable = 'off';
            deleteEngine.Enable = 'off';
        else % Load newly selected engine
            LoadEngine_Callback
        end
    end

    function LoadEngine_Callback(source,eventdata,handles)
        % Set Define Engine box to selected engine
        engine = E(List.Value);
        name.String = engine.Name;
        parent.Value = find(cellfun(@(p) strcmpi(p,engine.Parent.Name),parent.String));
        distr.Value = engine.Distributed;
        turbine.Value = engine.Turbine;
        electric.Value = engine.Electric;
        prop.Value = engine.Propulsor;
            propulsor_Callback(prop)
        duct.Value = engine.Ducted;
        mirror.Value = engine.Mirror;
            mirror_Callback(mirror)
        starboard.Value = engine.Starboard;
        corotate.Value = engine.CoRotate;
        
        % Change sliders to new values
        etaS.Value = engine.eta;
        chordS.Value = engine.Chord;
        diamS.Value = engine.Diameter;
        if isa(engine.Parent,'SimpleFuselage')
            etaS.Max = 0.45;
        else
            etaS.Max = 1;
        end
    end

end
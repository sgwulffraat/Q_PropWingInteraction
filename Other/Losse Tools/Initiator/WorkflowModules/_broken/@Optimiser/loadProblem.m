%%% Load problem
function loadProblem(obj)

moduleInput = obj.Controller.getModuleInput('Optimiser');

if isfield(moduleInput,'problem')
    moduleInput = moduleInput.problem;
end

vis = get(0,'DefaultFigureVisible');
set(0,'DefaultFigureVisible','off');
obj.Controller.runModule('GeometryEstimation');
set(0,'DefaultFigureVisible',vis);

% objectives
if isfield(moduleInput,'objectives')
    obj.Problem.ObjFcn = {};
    obj.Problem.ObjScaling = {};
    obj.Problem.Labels.Objectives = {};
    
    % module input
    objs = moduleInput.objectives;
    if ~iscell(objs)
        objs = {objs};
    end
    for i=1:length(objs)
        addObjective(obj,objs{i});
    end    
elseif isempty(obj.Problem.ObjFcn)
    % default values
    o = struct;
    o.label  = 'PRE';
    o.module = 'PerformanceEstimation';
    o.value  = '-KPI.PRE';
    o.scaling = 1E-3;
    addObjective(obj,o);
    
    o = struct;
    o.label  = '(L/D)_{cruise}';
    o.module = 'PerformanceEstimation';
    o.value  = '-CruiseLD';
    o.scaling = 1E-1;
    addObjective(obj,o);
end

% design variables
if isfield(moduleInput,'designVars')
    obj.Problem.AssignFcn  = {};
    obj.Problem.UpperBound = [];
    obj.Problem.LowerBound = [];
    obj.Problem.Start    = [];
    obj.Problem.Selected = [];
    obj.Problem.DesignVarScaling  = {};
    obj.Problem.Labels.DesignVars = {};
    
    % module input
    vars = moduleInput.designVars;
    if ~iscell(vars)
        vars = {vars};
    end
    for i=1:length(vars)
        addDesignVar(obj,vars{i});
    end
elseif isempty(obj.Problem.AssignFcn)
    obj.Problem.Labels.DesignVars = {};
    setDefaultDesignVars(obj);
end

% constraints
if isfield(moduleInput,'constraints')
	obj.Problem.Labels.Constraints = {};
    obj.Problem.ConFcn = {};    
    
    con = moduleInput.constraints;
    if ~iscell(con)
        con = {con};
    end
    for i=1:length(con)
        addConstraint(obj,con{i});
    end
end

% modules
if isfield(moduleInput,'moduleList')
    moduleList = moduleInput.moduleList;
    
    if ischar(moduleList)
        moduleList = regexp(moduleList,'\w+','match');
    end
    
    if ~iscell(moduleList)
        moduleList = {moduleList};
    end
    
    obj.Problem.ModuleList = moduleList;
elseif isempty(obj.Problem.ModuleList)
    obj.Problem.ModuleList = {'GeometryEstimation','DesignConvergence'};
end

% algorithm
if isfield(moduleInput,'algorithm')
    obj.Problem.Algorithm = moduleInput.algorithm;
elseif isempty(obj.Problem.Algorithm)
    obj.Problem.Algorithm = 'genetic';
end

% set enabled design variables
if isfield(moduleInput,'selected')
    obj.Problem.Selected = moduleInput.Selected;
end

end

%% sets the default design variables
function setDefaultDesignVars(obj)

AR = obj.Controller.Aircraft.ConfigurationParameters.WingAspectRatio;

v = struct;
v.label = 'Aspect ratio';
v.type  = 'ConfigurationParameter';
v.value = 'WingAspectRatio';
v.start = AR;
v.lowerBound = 6;%8
v.upperBound = 18;%15

%if AR <= 9
 %   v.lowerBound = AR - 2;
%end

%if AR >= 14
 %   v.upperBound = AR + 2;
%end

addDesignVar(obj,v);

allParts = obj.Controller.Aircraft.findPart('AllParts');

for i=1:length(allParts)
    % all wings
    if isa(allParts{i},'Wing') || isa(allParts{i},'BoxWing')
        if ~strcmpi(allParts{i}.Name,'Main Wing')
            continue;
        end;
        
        x = obj.Controller.getSetting('MainWingXPosition');

        % wing x-position
        v = struct;
        v.label  = 'Wing x-position';
        v.module = 'GeometryEstimation';
        v.value  = 'MainWingXPosition';
        v.lowerBound = 0.35;%max(x-0.15,0);
        v.upperBound = 0.6;%min(x+0.15,1);
        addDesignVar(obj,v);
    end
    
    if isa(allParts{i},'Fuselage')
        % fuselage diameter
        v = struct;
        v.label = 'Fuselage diameter';
        v.type  = 'ConfigurationParameter';
        v.value = 'FuselageDiameter';
        v.lowerBound = 3;%allParts{i}.Diameter .* 0.75;
        v.upperBound = 6;%allParts{i}.Diameter .* 1.25;
        addDesignVar(obj,v);
        
    elseif isa(allParts{i},'Wing') && strcmpi(allParts{i}.Type,'MainWing')
        % kink
        if length(allParts{i}.Sections) >= 3
            
            % kink twist
            v = struct;
            v.label  = 'Kink twist';
            v.module = 'GeometryEstimation';
            v.value  = 'KinkTwist';
            v.lowerBound = -5;%allParts{i}.Twists(2) - 5;
            v.upperBound = 5;%allParts{i}.Twists(2) + 5;
            addDesignVar(obj,v);
        end
        
        % sweep
        sweepQC = abs(allParts{i}.Sweeps(0.25));
        sweep = sweepQC(1);
        v = struct;
        v.label  = 'Sweep angle';
        v.module = 'GeometryEstimation';
        v.value  = 'WingSweep';
        v.start  = sweep;
        v.lowerBound = 0;
        v.upperBound = 40;%35; % forward sweep governed by Aircraft.ConfigurationParameters.ForwardSweep
        addDesignVar(obj,v);        
        
        % taper
        taper = prod(allParts{i}.Tapers);
        v = struct;
        v.label  = 'Taper ratio';
        v.module = 'GeometryEstimation';
        v.value  = 'WingTaper';
        v.lowerBound = 0.35;%taper * 0.75;
        v.upperBound = 0.65;%taper * 1.25;
        addDesignVar(obj,v);
        
        % root twist
        twist = allParts{i}.Twists(1);
        v = struct;
        v.label  = 'Root twist';
        v.module = 'GeometryEstimation';
        v.value  = 'RootTwist';
        v.lowerBound = -5;%twist - 5;
        v.upperBound = 5;%twist + 5;
        addDesignVar(obj,v);
        
        % tip twist
        twist = allParts{i}.Twists(end);
        v = struct;
        v.label  = 'Tip twist';
        v.module = 'GeometryEstimation';
        v.value  = 'TipTwist';
        v.lowerBound = -5;%twist - 5;
        v.upperBound = 5;%twist + 5;
        addDesignVar(obj,v);
        
        % section t/c
        if length(allParts{i}.TcRatios) == 2
            sections = {'root','tip'};
        else
            sections = {'root','kink','tip'};
        end
        
        for j=1:length(allParts{i}.TcRatios)
            tc = allParts{i}.TcRatios(j);
            v = struct;
            v.label = sprintf('t/c %s section %u',sections{j});
            v.function = true;
            v.value = sprintf('a.Parts.MainWing.TcRatios(%u) = x',j);
            v.start = tc;
            v.lowerBound = 0.08;%tc * 0.75;
            v.upperBound = 0.18;%tc * 1.25;
            addDesignVar(obj,v);
        end
        
        % dihedral
        wingloc = obj.Controller.Aircraft.ConfigurationParameters.WingLocation;
        
        dihedral = allParts{i}.Dihedrals(1);
        v = struct;
        v.label  = 'Dihedral angle';
        v.module = 'GeometryEstimation';
        v.value  = 'WingDihedral';
        v.start  = dihedral;
        v.lowerBound = -5;%dihedral - 5;
        v.upperBound = 10;%dihedral + 5;
        
        if strcmpi(wingloc,'low') && dihedral - 5 < 0
            v.lowerBound = 0;
        end
        
        addDesignVar(obj,v);
        
    elseif isa(allParts{i},'BoxWing')
        wings  = {'FrontWing','RearWing'};
        winglabels = {'FW','RW'};
        
        % sweep
        SweepsQC = abs(allParts{i}.FrontWing.Sweeps(.25));
        sweep = SweepsQC(1);
        v = struct;
        v.label  = 'Sweep angle';
        v.module = 'GeometryEstimation';
        v.value  = 'WingSweep';
        v.start  = sweep;
        v.lowerBound = 0;
        v.upperBound = 40;%35; % forward sweep governed by Aircraft.ConfigurationParameters.ForwardSweep
        addDesignVar(obj,v);           
        
        % taper
        taper = prod(allParts{i}.FrontWing.Tapers);
        v = struct;
        v.label  = 'Taper ratio';
        v.module = 'GeometryEstimation';
        v.value  = 'WingTaper';
        v.lowerBound = taper * 0.75;
        v.upperBound = taper * 1.25;
        addDesignVar(obj,v);         
        
        % section t/c
        if length(allParts{i}.FrontWing.TcRatios) == 2
            sections = {'root','tip'};
        else
            sections = {'root','kink','tip'};
        end
        
        for k=1:length(wings)
            tcs = allParts{i}.(wings{k}).TcRatios;
            for j=1:length(tcs);
                tc = tcs(j);
                v = struct;
                v.label = sprintf('%s t/c %s section %u',winglabels{k},sections{j});
                v.function = true;
                v.value = sprintf('a.Parts.MainWing.%s.TcRatios(%u) = x',wings{k},j);
                v.start = tc;
                v.lowerBound = 0.06;%tc * 0.75;
                v.upperBound = 0.18;%tc * 1.25;
                addDesignVar(obj,v);
            end            
        end
    end
end

end
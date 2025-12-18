%%% Restores the default options
function resetOptions(obj)
% general
obj.Options.General = struct;
obj.Options.General.MaxDesignVars = 5;       % max number of design variables in Optimiser.run()
obj.Options.General.ShowPlots     = true;
obj.Options.General.MaxTime       = Inf; % in seconds (default 2 hours)
obj.Options.General.UseCache      = true;
obj.Options.General.TolCache      = eps;
obj.Options.General.PoolSize      = feature('numCores');
obj.Options.General.SensScaleFactor = 0.5;   % scales boundaries for sensitivity analysis [0,1]

% optimisation: genetic
obj.Options.Genetic = struct;
obj.Options.Genetic.Display        = 'final';
obj.Options.Genetic.Generations    = 20;
obj.Options.Genetic.EliteCount     = 2;
obj.Options.Genetic.PopulationSize = 20;
obj.Options.Genetic.StallGenLimit  = 50;
obj.Options.Genetic.UseParallel    = 'always';

% optimisation: gradient
obj.Options.Gradient = struct;
obj.Options.Gradient.Display       = 'final';
obj.Options.Gradient.Algorithm     = 'sqp';
obj.Options.Gradient.UseParallel   = 'never';
% obj.Options.Gradient.MaxFunEvals   = 150;
obj.Options.Gradient.DiffMinChange = 1E-3;

% optimisation: hybrid
obj.Options.Hybrid = struct;
obj.Options.Hybrid.MaxFunEvals = 1000;


% sensitivity: elementary effects method
obj.Options.ElemEffects = struct;
obj.Options.ElemEffects.Grid         = 4;
obj.Options.ElemEffects.Trajectories = 4;
obj.Options.ElemEffects.Retries      = 5;

%% override options from settings file

% results directory
resultsDir1 = obj.Controller.getSetting('Optimiser-ResultsDir');
resultsDir2 = obj.Controller.getSetting('Optimiser-General-ResultsDir');
if ~sum(isnan(resultsDir1)) && ischar(resultsDir1)
    obj.ResultsDirectory = resultsDir1;
elseif ~sum(isnan(resultsDir2)) && ischar(resultsDir2)
    obj.ResultsDirectory = resultsDir2;
else
    obj.ResultsDirectory = ['Data' filesep 'Optimiser' filesep];
end

% debug
debug1 = obj.Controller.getSetting('Optimiser-Debug');
debug2 = obj.Controller.getSetting('Optimiser-General-Debug');
if ~isnan(debug1)
    obj.Debug = isequal(debug1,true);
elseif ~isnan(debug2)
    obj.Debug = isequal(debug2,true);
else
    obj.Debug = true; % enable debug by default, for now
end

key = class(obj);
settingnames = fieldnames(obj.Controller.Settings);
for i=1:length(obj.Controller.Settings)
    name = settingnames{i};
    val = obj.Controller.Settings.(name);
    
    % tokenise: (1) classname (2) category (3) option
    tokens = regexp(name,'(\w+)','match');
    
    % match at least 'Optimiser-..'
    if ~strcmpi(tokens{1},key)
        continue;
    end
    
    % general options do not require -General- specifier
    if length(tokens) == 2
        if ismember(tokens{2},{'Debug','ResultsDir'})
            continue; % ignore these properties
        elseif isfield(obj.Options.General,tokens{2})
            tokens{3} = tokens{2};
            tokens{2} = 'General';
        end
    end
    
    % other options category struct must exist
    if length(tokens) == 3 %&& sum(ismember(fieldnames(obj.Options),tokens{2}))
        obj.Options.(tokens{2}).(tokens{3}) = val;
        continue;
    end
    
    if obj.Debug
        warning('Optimiser:resetOptions','Ignoring invalid optimiser option: %s',name);
    end
end

end
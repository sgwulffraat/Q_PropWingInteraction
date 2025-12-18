%%% Optimisation routine
function optimise(obj)
%% initalization

% delete old data
delete(sprintf(obj.WorkerFileFormat,'*'));

% initialize problem setup
initProblem(obj);

% when resuming do not clear
if ~isfield(obj.Data,'Resume') || isempty(fieldnames(obj.Data.Resume))
    obj.Results.Optimisation = struct;
end

% no visible figures
vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');

% get number of physical processor cores
cores = feature('numCores');

if ~isfield(obj.Options.(obj.Data.Algorithm),'UseParallel')
    obj.Options.(obj.Data.Algorithm).UseParallel = 'never';
end

% consider hybrid as genetic for parallel mode detection
if strcmpi(obj.Data.Algorithm,'hybrid')
    pseudoAlgorithm = 'Genetic';
else
    pseudoAlgorithm = obj.Data.Algorithm;
end

dataFile = generateFileName(obj);

% check if parallel mode is enabled
if strcmpi(obj.Options.(pseudoAlgorithm).UseParallel,'always')
    if cores <= 1
        error('Optimiser:optimise','Parallel mode requires two or more processor cores');
    end
    
    parallelWorkers = obj.Options.General.PoolSize;
    
    if mod(parallelWorkers,1) ~= 0
        error('Optimiser:optimise','Options.General.PoolSize should be an integer');
    end    
    
    if parallelWorkers < 2
        error('Optimiser:optimise','Options.General.PoolSize needs to be at least 2');
    end
    
    if parallelWorkers > cores
        error('Optimiser:optimise', 'Options.General.PoolSize cannot exceed the number or physical processor cores (%u)', cores);
    end
    
    obj.Data.UseParallel = true;
else
    obj.Data.UseParallel = false;
    parallelWorkers = 0;  
end

%% optimisation process
createWorkers(obj,parallelWorkers);

% create multiple copies
obj.showMessage(sprintf('Using %u worker(s) (cores=%u, parallel=%u)',parallelWorkers+1,cores,parallelWorkers));

try
    % reset all modules and results
    obj.Controller.resetAllModules('SizingModules');
    obj.Controller.resetAllModules('AnalysisModules');

    % make sure that the aircraft geometry is set
    obj.Controller.runModule('GeometryEstimation');

    % run the other modules
    runModules(obj);
catch err
    obj.showMessage('Failed to perform initial run of the Initiator');
    rethrow(err);
end

% initialize baseline data
obj.Results.Optimisation.Labels = obj.Data.Problem.Labels;
obj.Results.Optimisation.Original.Modules  = getAllModuleResults(obj,obj.Controller);
obj.Results.Optimisation.Original.Aircraft = obj2struct(obj.Controller.Aircraft);
obj.Results.Optimisation.Original.FigureFile = strrep(dataFile,'.mat','_original.fig');

% save geometry plot
obj.Controller.WorkflowModules.PlotTool.plotGeometry();
hgsave(gcf,strcat(obj.ResultsDirectory,obj.Results.Optimisation.Original.FigureFile));

try
    % objective
    o = getObjValues(obj,obj.Controller,1);
    obj.Results.Optimisation.Original.ObjValue = o;
    obj.Results.Optimisation.Original.ScaledObjValue = o * obj.Data.Problem.ObjScaling{1};
    % constraints
    [cin,ceq] = getConValues(obj,obj.Controller,obj.Data.Problem.ScaledStart);
    obj.Results.Optimisation.Original.Constraints.Equality   = ceq;
    obj.Results.Optimisation.Original.Constraints.Inequality = cin;
    obj.showMessage(sprintf('Unoptimised objective value: %.4f',obj.Results.Optimisation.Original.ObjValue));
catch err
    obj.showMessage('Objective could not be obtained');
    rethrow(err);
end

% initialize intermediate data
obj.Data.StartTimeId = tic;
obj.Data.Stop        = false;
obj.Data.HasInit     = false;
obj.Data.Iteration   = 1;

% run optimisation algorithm
tid = tic;
feval(sprintf('%sAlgorithm',lower(obj.Problem.Algorithm)),obj);
t = toc(tid);

% close matlab pool
poolsize = matlabpool('size');
if obj.Data.UseParallel && poolsize > 0
    obj.Data.ParallelWorker.delete; %avoid warning
    matlabpool close
end

%% results

% rescale results
obj.Results.Optimisation.Final.ScaledDesignVars = obj.Results.Optimisation.Final.DesignVars;
obj.Results.Optimisation.Final.ScaledObjValue   = obj.Results.Optimisation.Final.ObjValue;
obj.Results.Optimisation.Final.ObjValue         = obj.Results.Optimisation.Final.ObjValue / obj.Data.Problem.ObjScaling{1};
obj.Results.Optimisation.Final.DesignVars       = unscalevar(obj,obj.Results.Optimisation.Final.DesignVars);

% compute and save final aircraft data
try
    obj.showMessage('Calculating final aircraft');
    obj.Controller.resetAllModules('SizingModules');
    obj.Controller.resetAllModules('AnalysisModules');
    setDesignVars(obj,obj.Controller,obj.Results.Optimisation.Final.DesignVars);
    runModules(obj);
catch err
    obj.showMessage('Failed to perform final run of the Initiator');
    rethrow(err);
end

% final aircraft data
obj.Results.Optimisation.Final.Aircraft = obj2struct(obj.Controller.Aircraft);
obj.Results.Optimisation.Final.Modules  = getAllModuleResults(obj);
obj.Results.Optimisation.Final.FigureFile = strrep(dataFile,'.mat','_final.fig');

% save geometry plot
obj.Controller.WorkflowModules.PlotTool.plotGeometry();
obj.Controller.WorkflowModules.PlotTool.addPlot(gcf,'Final_aircraft',class(obj));
hgsave(gcf,strcat(obj.ResultsDirectory,obj.Results.Optimisation.Final.FigureFile));
close gcf;

% show result messages
imprAbs = - (obj.Results.Optimisation.Final.ObjValue - obj.Results.Optimisation.Original.ObjValue);
imprRel = imprAbs / abs(obj.Results.Optimisation.Original.ObjValue)*100;
imprStr = sprintf('%.4f',imprAbs);

if ~isinf(imprRel)
    imprStr = strcat(imprStr,sprintf(' (%.2f%%)',imprRel));
end

obj.showMessage(sprintf('Minimum of %.4f found for design variables [%s] in %.2f minutes',obj.Results.Optimisation.Final.ObjValue,num2str(obj.Results.Optimisation.Final.DesignVars,'%.4f '),t/60));
obj.showMessage(sprintf('Original objective of %.4f has been improved by %s',obj.Results.Optimisation.Original.ObjValue,imprStr));

% save results
saveData(obj,dataFile);

% show plots
if obj.Options.General.ShowPlots
    showOptimPlots(obj);
end

if ~obj.Debug
    delete(sprintf(obj.WorkerFileFormat,'*'));
    delete(strrep(obj.Controller.XMLFile, '.xml', '_*.xml'));
end

% restore setting
set(0, 'DefaultFigureVisible', vis);

end
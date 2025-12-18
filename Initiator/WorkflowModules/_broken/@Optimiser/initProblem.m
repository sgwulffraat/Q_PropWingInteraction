%%% Initialize problem setup
function initProblem(obj)

loadProblem(obj);

errId = 'Optimiser:initProblem';

% clean up any intermediate data
if ~isfield(obj.Data,'Resume') || isempty(fieldnames(obj.Data.Resume))
    obj.Data = struct;
else
    obj.Data = struct('Resume',obj.Data.Resume); 
end

%% check dimensions
if isempty(obj.Problem.ObjFcn)
    error(errId,'Problem.ObjFcn cannot be empty');
end

if isempty(obj.Problem.AssignFcn)
    error(errId,'Problem.AssignFcn cannot be empty');
end

if isempty(obj.Problem.ModuleList)
    error(errId,'Problem.ModuleList cannot be empty');
end

if sum(eq(size(obj.Problem.AssignFcn),size(obj.Problem.LowerBound))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.LowerBound must have the same size as Problem.AssignFcn');
end

if sum(eq(size(obj.Problem.AssignFcn),size(obj.Problem.UpperBound))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.UpperBound must have the same size as Problem.AssignFcn');
end

if sum(eq(size(obj.Problem.AssignFcn),size(obj.Problem.Start))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.Start must have the same size as Problem.AssignFcn');
end

if sum(eq(size(obj.Problem.AssignFcn),size(obj.Problem.Selected))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.Selected must have the same size as Problem.AssignFcn');
end

if ~isempty(obj.Problem.Labels.Objectives) && sum(eq(size(obj.Problem.ObjFcn),size(obj.Problem.Labels.Objectives))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.Labels.Objectives must have the same size as Problem.ObjFcn');
end

if ~isempty(obj.Problem.Labels.DesignVars) && sum(eq(size(obj.Problem.AssignFcn),size(obj.Problem.Labels.DesignVars))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.Labels.DesignVars must have the same size as Problem.AssignFcn');
end

if ~isempty(obj.Problem.Labels.Constraints) && sum(eq(size(obj.Problem.ConFcn),size(obj.Problem.Labels.Constraints))) ~= 2
    error(errId,'Matrix dimensions must agree: Problem.Labels.DesignVars must have the same size as Problem.AssignFcn');
end

d = obj.Problem.UpperBound - obj.Problem.Start;
if ~isempty(d(d<0))
    error(errId,'Start vector should not exceed the upper bound');
end

d = obj.Problem.LowerBound - obj.Problem.Start;
if ~isempty(d(d>0))
    error(errId,'Start vector should not exceed the lower bound');
end

d = obj.Problem.UpperBound - obj.Problem.LowerBound;
if sum(d>0) ~= length(d)
    error(errId,'Upper and lower bound may not overlap');
end

%% check type
if ~iscell(obj.Problem.ObjFcn)
    error(errId,'Problem.ObjFcn must be a cell array');
end

if ~iscell(obj.Problem.AssignFcn)
    error(errId,'Problem.AssignFcn must be a cell array');
end

if ~iscell(obj.Problem.ConFcn)
    error(errId,'Problem.ConFcn must be a cell array');
end

if sum(isinf(obj.Problem.LowerBound)) > 0 || sum(isnan(obj.Problem.LowerBound)) > 0 
    error(errId,'Lower bound cannot be inf or NaN');
end

if sum(isinf(obj.Problem.UpperBound)) > 0 || sum(isnan(obj.Problem.UpperBound)) > 0 
    error(errId,'Upper bound cannot be inf or NaN');
end

if sum(isinf(obj.Problem.Start)) > 0 || sum(isnan(obj.Problem.Start)) > 0 
    error(errId,'Start vector cannot be inf or NaN');
end

algFile = sprintf('@Optimiser%s%sAlgorithm',filesep,lower(obj.Problem.Algorithm));
if isempty(obj.Problem.Algorithm) || exist(algFile) ~= 2
    error(errId,'Unknown algorithm ''%s''. Could not find function file ''%s''',obj.Problem.Algorithm,algFile); 
end

if ~exist(obj.ResultsDirectory,'dir')
    error(errId,'Results directory ''%s%s%s'' does not exist.',pwd(),filesep,obj.ResultsDirectory); 
end

%% Initalize obj.Data

% determine selected variables and put them in obj.Data.Selected
% obj.Data.Selected = find(obj.Problem.Selected~=0);
% 
% % create design variable labels
% if isempty(obj.Problem.Labels.DesignVars)
%     obj.Data.Labels.DesignVars   = cellfun(@(x)sprintf('x(%u)',x),num2cell(1:size(obj.Problem.AssignFcn,2)),'UniformOutput',false);
%     obj.Data.Labels.SelectedVars = cellfun(@(x)sprintf('x(%u)',x),num2cell(1:length(obj.Data.Selected)),'UniformOutput',false);
% else
%     obj.Data.Labels.DesignVars   = obj.Problem.Labels.DesignVars;
%     obj.Data.Labels.SelectedVars = obj.Problem.Labels.DesignVars(obj.Data.Selected);
% end
% 
% % create objective labels
% if isempty(obj.Problem.Labels.Objectives)
%     obj.Data.Labels.Objectives = cellfun(@(x)sprintf('obj(%u)',x),num2cell(1:size(obj.Problem.ObjFcn,2)),'UniformOutput',false);
% else
%     obj.Data.Labels.Objectives = obj.Problem.Labels.Objectives;
% end
% 
% % create constraint labels
% if isempty(obj.Problem.Labels.Constraints)
%     obj.Data.Labels.Constraints = cellfun(@(x)sprintf('con(%u)',x),num2cell(1:size(obj.Problem.ConFcn,2)),'UniformOutput',false);
% else
%     obj.Data.Labels.Constraints = obj.Problem.Labels.Constraints;
% end
% 
% % set lb,ub,start for selected design variables
% obj.Data.LowerBound = obj.Problem.LowerBound(obj.Data.Selected);
% obj.Data.UpperBound = obj.Problem.UpperBound(obj.Data.Selected);
% obj.Data.Start      = obj.Problem.Start(obj.Data.Selected);
obj.Data.Algorithm  = [upper(obj.Problem.Algorithm(1)) obj.Problem.Algorithm(2:end)];

% % format result file <aircraft>_<date>.mat
% obj.Data.ResultsFile = sprintf('%s_%s.mat', strrep(obj.Controller.XMLFile,'.xml',''), ...
%                                             datestr(now,'yyyymmdd_HHMMSS'));

obj.Data.Problem = obj.Problem;

% use the selected design variables to create the actual problem statement
idx = find(obj.Problem.Selected~=0);
obj.Data.Problem.AssignFcn  = obj.Problem.AssignFcn(idx);
obj.Data.Problem.LowerBound = obj.Problem.LowerBound(idx);
obj.Data.Problem.UpperBound = obj.Problem.UpperBound(idx);
obj.Data.Problem.Start      = obj.Problem.Start(idx);
obj.Data.Problem.Selected   = obj.Problem.Selected(idx);
obj.Data.Problem.Labels.DesignVars = obj.Problem.Labels.DesignVars(idx);
obj.Data.Problem.DesignVarScaling  = obj.Problem.DesignVarScaling(idx);

% scale boundaries and starting point
obj.Data.Problem.ScaledLB    = zeros(size(idx));
obj.Data.Problem.ScaledUB    = zeros(size(idx));
obj.Data.Problem.ScaledStart = zeros(size(idx));

for i=1:length(obj.Data.Problem.Start)
    if strcmpi(obj.Data.Problem.DesignVarScaling{i},'auto')
        % normalise to [-1,1]
        obj.Data.Problem.ScaledLB(i) = -1;
        obj.Data.Problem.ScaledUB(i) = 1;
        
        lb = obj.Data.Problem.LowerBound(i);
        ub = obj.Data.Problem.UpperBound(i);        
        
        obj.Data.Problem.ScaledStart(i) = (2*obj.Data.Problem.Start(i) - (ub + lb)) / (ub - lb);
    else
        f = obj.Data.Problem.DesignVarScaling{i};
        obj.Data.Problem.ScaledLB(i)    = obj.Data.Problem.LowerBound(i) * f;
        obj.Data.Problem.ScaledUB(i)    = obj.Data.Problem.UpperBound(i) * f;
        obj.Data.Problem.ScaledStart(i) = obj.Data.Problem.Start(i) * f;
    end
end

% create results directory
if ~exist(obj.ResultsDirectory,'dir')
    mkdir(obj.ResultsDirectory);
end

end
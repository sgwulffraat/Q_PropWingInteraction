%%% Find results of a design vector
% x: design vector
% match: matching result data
function [match] = findCache(obj,x,varargin)

match = struct;

if ~obj.Options.General.UseCache || (~obj.Data.HasInit && ~strcmpi(obj.Problem.Algorithm,'genetic'))
    return;
end

history = [];

if isfield(obj.Results.Optimisation,'ObjEvals') && isfield(obj.Results.Optimisation,'ConEvals')
    % merge data
    history = [obj.Results.Optimisation.ObjEvals obj.Results.Optimisation.ConEvals];
end

if ~isempty(varargin)
    % add secondary cache source (e.g. worker data)
    if ~isempty(varargin{1}.ObjData)
        history = [history varargin{1}.ObjData];
    end    
    if ~isempty(varargin{1}.ConData)
        history = [history varargin{1}.ConData];
    end
end

if isempty(history)
    return;
end

designVarHistory = cell2mat({history(:).DesignVars}');

% find matching rows
matchIds = find(sum(abs(designVarHistory - repmat(x, size(designVarHistory,1), 1)) <= obj.Options.General.TolCache,2) == length(x)); 

if ~isempty(matchIds)
    % pick first row that matched
    matchId = matchIds(1);
    match = history(matchId);

%         if obj.Debug
%             fprintf('Cache: x=[%s] of funeval %u \n', num2str(x,4), matchId);
%             % num2str(designVarHistory(matchId,:),4),
%         end
end

end
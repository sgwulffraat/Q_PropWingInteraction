% Get the objective values
function [o] = getObjValues(obj,c,varargin)

% assign shortcuts 
m  = c.WorkflowModules.Optimiser.Modules;
a  = c.Aircraft;
a0 = obj.Aircraft; % original aircraft        

% obtain objectives
objrange = 1:length(obj.Problem.ObjFcn);

% option to specify which objectives to calculate
if length(varargin) >= 1
    objrange = varargin{1};
end

o = zeros(1,length(objrange));

for i=objrange
    if ischar(obj.Problem.ObjFcn{i})
        o(i) = eval(obj.Problem.ObjFcn{i});
    elseif isa(obj.Problem.ObjFcn{i},'function_handle')
        o(i) = feval(obj.Problem.ObjFcn{i},c,obj.Controller);
    else
        error('Optimiser:getObjValues','Assign function should be a string or function handle.');
    end        

end

end
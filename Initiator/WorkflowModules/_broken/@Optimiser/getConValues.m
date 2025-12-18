% Get constraints
function [cin,ceq] = getConValues(obj,C,x)

% assign shortcuts
M  = C.WorkflowModules.Optimiser.Modules;
A  = C.Aircraft;
A0 = obj.Aircraft; % original aircraft  

cin = []; % inequality constraints
ceq = []; % equality constraints

% obtain constraints
for i=1:length(obj.Problem.ConFcn)
    if ischar(obj.Problem.ConFcn{i})
        [cin1,ceq1] = eval(obj.Problem.ConFcn{i});
    elseif isa(obj.Problem.ConFcn{i},'function_handle')
        [cin1,ceq1] = feval(obj.Problem.ConFcn{i},C,obj.Controller,x);
    else
        error('Optimiser:getConValues','Assign function should be a string or function handle.');
    end
    
    cin = [cin cin1];
    ceq = [ceq ceq1];
end

end
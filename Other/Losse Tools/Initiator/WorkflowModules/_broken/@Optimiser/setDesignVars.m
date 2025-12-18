%%% Sets the design variables
% c: controller object
% xdes: design vector
function setDesignVars(obj,c,xdes)
    % c   : controller object
    % xdes: design values

    % assign shortcuts
    m  = c.WorkflowModules.Optimiser.Modules;
    a  = c.Aircraft;
    a0 = obj.Aircraft; % original aircraft

    % assign design variables
    for i=1:length(obj.Data.Problem.AssignFcn)
        x = xdes(i);

        if ischar(obj.Data.Problem.AssignFcn{i})
            evalc(obj.Data.Problem.AssignFcn{i});
        elseif isa(obj.Data.Problem.AssignFcn{i}, 'function_handle')
            feval(obj.Data.Problem.AssignFcn{i},c,obj.Controller,x);
        else
            error('Optimiser:setDesignVars','Assign function should be a string or function handle.');
        end
    end
end
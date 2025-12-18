%%% Runs sensitivity analysis and optimisation
function run(obj)

maxVars = obj.Options.General.MaxDesignVars;

initProblem(obj);

selected = find(obj.Problem.Selected~=0);
if length(selected) > maxVars
    obj.showMessage(sprintf('More than %u design variables found; starting sensitivity analysis',maxVars));
    sensitivity(obj);
    
    selected = find(obj.Problem.Selected~=0);
    
    obj.showMessage(sprintf('Selected design variables: [%s]',num2str(selected)));
else
    obj.showMessage(sprintf('No more than %u design variables found; skipping sensitivity analysis',maxVars));
end

optimise(obj);

end
%%% Resume optimisation
% fileName: results file
function resume(obj,fileName)

% load data
loadData(obj,fileName);

% adjust starting point
if sum(strcmpi(obj.Results.Optimisation.Algorithm.Name,{'genetic','hybrid'})) == 1
   obj.Options.Genetic.InitialPopulation = obj.Results.Optimisation.Algorithm.Population;
   obj.Options.Genetic.InitialScores     = obj.Results.Optimisation.Algorithm.Scores;
elseif strcmpi(obj.Results.Optimisation.Algorithm.Name,'gradient')
    obj.Problem.Start = obj.Results.Optimisation.Final.DesignVars;
else
    error('Optimiser:resume','Unknown algorithm found: %s',obj.Results.Optimisation.Algorithm.Name);
end

% store previous results
obj.Data.Resume.ObjEvals = obj.Results.Optimisation.ObjEvals;
obj.Data.Resume.ConEvals = obj.Results.Optimisation.ConEvals;

optimise(obj);

obj.Data.Resume = struct;

end
function run(obj)
%RUN Runs DesignConvergence
t0 = clock;

% Converge the MTOM
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    obj.convergeWeightsHybrid;
else
    obj.convergeWeights;
end

obj.showMessage(sprintf('Total time: %.2fs',etime(clock,t0)));

% Store controller of the converged aircraft
C = obj.Controller;
save([obj.Aircraft.Name '-converged' '.mat'],'C')

if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    C.runModule('PlotTool');
    SaveData(obj,'./HybridRuns/');
end

run@WorkflowModule(obj);

end

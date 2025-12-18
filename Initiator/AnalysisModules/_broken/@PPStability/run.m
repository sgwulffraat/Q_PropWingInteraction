function run(obj)
% RUN Run method of the PPStability module
% Run module only for Prandtl Planes
 
Aircraft.PrintScreen = 0;      % Print downwash results to screen
Aircraft.ShowFigures = 1;      % Display figures
Aircraft.OutputFile  = 0;      % Generate output file
 
if strcmp(obj.Aircraft.Type,'Prandtl');
%      [Aircraft,Aero,Dir] = DependentVariables(obj,Aircraft);
     [DEHDAMalcom] = FlowInterference(obj);
     [Hcontrol, Hstability, Htrim, h, hcontrol, hstability, htrim, dedaDATCOM, SM] = CGLimit2(obj, DEHDAMalcom);
     
    % Write out results
    obj.Results.Hcontrol = Hcontrol;
    obj.Results.Hstability = Hstability;
    obj.Results.h = h;
    obj.Results.hcontrol = hcontrol;
    obj.Results.hstability = hstability;
    obj.Results.DownwashGradient.malcomDEHDA = DEHDAMalcom.Jet;
    obj.Results.DownwashGradient.datcomDEHDA = dedaDATCOM;

    msg = strcat([' SM: ' num2str(SM)]);
    obj.showMessage(msg);
end

run@AnalysisModule(obj);

end

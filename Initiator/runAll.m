function runAll(prefix)

if nargin == 0
    prefix = '';
end

addpath(genpath(fullfile('Tools','TIXI')));

allFiles = dir('*.xml');
allNames = {allFiles.name};
runFiles = allNames(startsWith(allNames, prefix) & ...
    ~startsWith(allNames, 'settings'));

global Output

for idx = 1:length(runFiles)
    % check if it's an input file
    h = tixiOpenDocument(runFiles{idx});
    isInputFile = tixiCheckElement(h,'/initiator');
    tixiCloseDocument(h);
    if isInputFile
        % check if already converged
        [~,name] = fileparts(runFiles{idx});
        if ~exist([name '-converged.mat'],'file')
            clear functions
            disp(['Running: ' runFiles{idx}]);
            try
%                 Initiator(runFiles{idx});
                clear c;
                close all;
                c = InitiatorController(runFiles{idx},1);
                c.runModule('DesignConvergence');
            catch
                continue
            end
        else
            C = load([name '-converged.mat']);
            obj.Controller = C.C;
            a = C.C.Aircraft;
            obj.Aircraft = a;
            Output.Aircraft = name;
            open(['HybridRuns/Data/Figures/' name  '/Drag Breakdown.fig']);
            get(0,'Children');
            figure(26)
            copyobj(allchild(1),26);
            clf(1);
            Output = CollectData(obj,a);
            close all
        end
    else
        warning('File %s ignored',runFiles{idx});
    end
    Outputs(idx) = Output;
end

%keyboard to pause before writing, in case there's an error in the output
%structure
%keyboard
writetable(struct2table(Outputs),'collectedOutputs.xlsx');

end

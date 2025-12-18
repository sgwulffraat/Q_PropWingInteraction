function C = RunSensitivity()
% run Initiator and store some sensitivies

% Aircraft
AC = {'Falcon7X'};% 'Citation-II','Learjet45', 'Falcon20' 'G650','Phenom300' ,'Falcon7X' 'F100','A320-200','B747-100', 'B767-300ER'

% % Laminar PDE detail (wing/htail/vtail/nacelles on each column)
% Detail = [0 0 0 1; 0 1 1 0; 1 0 0 0; 1 1 1 1]; 
% names = {'nac','emp','wing','all'};

ReTr = [3 5 10]*10^6;

for i = 1:length(AC)
    clc
    ac = AC{i};
    
    % Create storage folder
    folder = ['./SensitivyResults/' ac '/'];
	if ~exist(folder,'dir')
		mkdir(folder)
	end
	addpath(folder)
    
    % Run turbulent reference (PDEdetail setting should be [0 0 0])
    C = rerun(ac,'DesignConvergence');

    % Select turbulent data
    Data = selectData(C);
    
    % Save turbulent reference
    save([folder ac '_Re1.mat'],'Data');

    % Save turbulent convergence figures
    StorePlots(folder)

    % Implement laminar settings
    for j = 1:length(ReTr)
        % Update setting to new value
        C.setSetting('ReTransition',ReTr(j))
        
%     % Implement laminar settings
%     for j = 1:size(Detail,1)
%         % Update setting to new value
%         C.setSetting('PDEdetail',Detail(j,:))

        % Reconvergence
        C.runModule('DesignConvergence');

        % Select laminar data
        Data = selectData(C);

        % Store (partially) laminar result
%         save([folder ac '_lam_' names{j} '.mat'],'Data');
        save([folder ac '_Re' num2str(ReTr) '.mat'],'Data');
    end
end

end


%% Function to select all data I want to save per converged result
function Data = selectData(C)

    % Requirements
    R = C.Aircraft.Requirements;
    Data.Pax = R.Pax;
    Data.Range = R.Range;
    Data.Mach = R.CruiseMach;
    Data.Altitude = R.Altitude;
    Data.SFC = C.Aircraft.PerformanceParameters.SFC;
    Data.AspectRatio = C.Aircraft.ConfigurationParameters.WingAspectRatio;

	% Weights
	WR = C.getModuleResults(C.Aircraft.WeightMethod);
	
	Data.MTOM = WR.HarmonicMission.MTOM;
    Data.FF = WR.HarmonicMission.FFTotal;
    Data.FM_harm = WR.HarmonicMission.FM;
    Data.FM_max = WR.FerryMission.FM;
	Data.OEM = WR.OEM;
	
	% Aerodynamics
	DM = C.getModuleResults('DragModule');
	PDE = C.getModuleResults('ParasiteDragEstimation');
	
	Data.LDmax = DM.LDmax;
    Data.CD0.CD = PDE.CL;
	Data.CD0.Total = PDE.CD0;
	Data.CD0.Components = PDE.Components;
    
end

%% Function to store some figures
function [] = StorePlots(folder)
    
    % List of all open figures
    base = get(0,'Children');
    
    % Figure numbers (same selection as in my thesis report)
    figs = [1 2 3 11 15 23 21];

    for i = 1:length(base)
        handle = base(i);
        if ismember(handle.Number,figs)
            saveas(handle,[folder handle.Name]);
        end
    end
end
function estimateDuctedFanSystemInterpolate(obj)
%% Function Description
% This function is used to quickly determine required aspect ratio of the
% ducted fan system. 

% It is found that there exists an 1/x relation between the
% HTailEffectiveness and ARduct. By inverting this relation, a quasi-linear
% approximation is acquired. For the lower aspect ratios (AR<1) this is 
% not the ideal way to go, but for sensity analysis it is a fast method. 

% Nick van den Dungen (2016)

%% Input

disp('Run: DFS Interpolation optimization running...')
tic

% Ranges of Aspect Ratio
ARmin = obj.Controller.getSetting('NacelleAspectRatioMin');
ARmax = obj.Controller.getSetting('NacelleAspectRatioMax');

AR          = [ARmin ARmax];                                    % [-]       Range of nacelleaspectratio 
RPM         = obj.Controller.Settings.rpm;                      % [1/min]   Propeller revolutions per minute
HTeffRef    = obj.Controller.Settings.htaileffectiveness;       % [-]       Reference HorizontalTailEffectiveness
FlightMode = 'Design';                                          % [-]       For stability reasons, most critical flight phase

FlightConditions.FlightMode = FlightMode;

%% Define 1/x curve

% 1st point
updateDFS(AR(1));
HTeffData1 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions);
HTeff1 = HTeffData1.HTailEffectiveness;
% 2nd point
updateDFS(AR(2));
HTeffData2 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions);
HTeff2 = HTeffData2.HTailEffectiveness;
HTeff = [HTeff1 HTeff2];
% Normalize the HTeff based on f(x)=1/x
HTeffN = 1./HTeff;

%% Interpolate
AR3 = interp1(HTeffN, AR, 1/HTeffRef);
AR3 = round(AR3,2);
updateDFS(AR3);
HTeffData3 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions);
HTeff3 = HTeffData3.HTailEffectiveness;

disp(['AR = ', num2str(AR3), ' , HTeff = ', num2str(HTeff3)])

%% Geometry update function
    function updateDFS(AR)
        % Update parameters
        obj.Controller.Settings.nacelleaspectratio = AR;
        % Estimate Engines
        obj.estimateEngines;
        obj.positionEngines;
        obj.estimatePylons;
    end

end


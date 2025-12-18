function estimateDuctedFanSytemNewton(obj)
% This function is used to size the ducted fan system. The
% rpm is retrieved from the settings file.

% NOTE that the Newton-Raphson method is used to find the optimal AR. Since
% the AR vs HTeff relation has an f(x)=1/x shape, this is used to get to a
% solution quickly. 

% Nick van den Dungen (2016)

%% Input

disp('Run: DFS Newton optimization running...')
tic

% Ranges of Aspect Ratio
ARmin = obj.Controller.getSetting('NacelleAspectRatioMin');
ARmax = obj.Controller.getSetting('NacelleAspectRatioMax');

AR          = [ARmin ARmax];                                    % [-]       Range of nacelleaspectratio 
RPM         = obj.Controller.Settings.rpm;                      % [1/min]   Propeller revolutions per minute
Margin      = 1e-3;
HTeffRef    = obj.Controller.Settings.htaileffectiveness;       % [-]       Reference HorizontalTailEffectiveness
MaxIter     = 20;                                               % [-]       Maximum number of iterations
FlightMode  = 'Design';                                         % [-]       For stability reasons, most critical flight phase

FligthConditions.FlightMode = FlightMode;

%% First Run

% 1st point
updateDFS(ARmin);
HTeffData1 = GeometryEstimation.getHTailEffectiveness(obj, FligthConditions, []);
HTeff1 = HTeffData1.HTailEffectiveness;
% 2nd point
updateDFS(ARmax);
HTeffData2 = GeometryEstimation.getHTailEffectiveness(obj, FligthConditions, []);
HTeff2 = HTeffData2.HTailEffectiveness;
HTeff = [HTeff1 HTeff2];
% Normalize the HTeff based on f(x)=1/x
HTeffN = 1./HTeff-1/HTeffRef;
Grads = [];

%% Loop

for i = 2:MaxIter
    % Get previous AR values
    AR1     = AR(i-1);
    AR2     = AR(i);
    % Get previous HTeff values
    HTeff1N = HTeffN(i-1);
    HTeff2N = HTeffN(i);
    % Get gradient based on previous AR points
    Gradient = (HTeff2N-HTeff1N)/(AR2-AR1);
    Grads = [Grads Gradient];
    % Compute next AR value
    AR3 = AR2-HTeff2N*1/Gradient;
    AR3 = round(AR3,2);
    % Check AR3 value
    if AR3<ARmin
        AR3 = ARmin;
    end
    if AR3>ARmax
        AR3 = ARmax;
    end
    disp(['iter = ', num2str(i), ', AR3 = ', num2str(AR2-HTeff2N*1/Gradient), ', selected AR3 = ', num2str(AR3)]);
    updateDFS(AR3);
    % Compute next HTeff value
    HTeffData3 = GeometryEstimation.getHTailEffectiveness(obj, FligthConditions, []);
    HTeff3 = HTeffData3.HTailEffectiveness;
    HTeff3N =(HTeff3-HTeffRef)/HTeffRef;
    % Store Results
    AR      = [AR AR3];
    HTeff   = [HTeff HTeff3];
    HTeffN  = [HTeffN HTeff3N];
    % Evaluate
    if abs(HTeff3N)<Margin && AR3>ARmin
        disp(['-> iter ', num2str(i), ' : AR = ', num2str(AR3), ' , HTeff = ', num2str(HTeff3)])
        obj.Aircraft.PerformanceParameters.HTailEffectiveness = HTeff3;
        break
    elseif (i == MaxIter && ~(abs(HTeff3N)<Margin && AR3>ARmin)) || (i == MaxIter && AR3<ARmin)
        AR3 = ARmin;
        disp('-> optimization failed')
    elseif AR3<ARmin
        AR3 = ARmin;
    end
end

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


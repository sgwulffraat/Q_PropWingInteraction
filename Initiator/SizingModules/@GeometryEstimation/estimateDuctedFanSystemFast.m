function estimateDuctedFanSystemFast(obj,HTailEffectiveness, WingApex)
%% Function Description
% This function is used to quickly determine the ideal value for the duct
% aspect ratio, which satisfies the horizontal tail effectiveness
% requirement. 

% It is found that there exists an 1/x relation between the
% HTailEffectiveness and ARduct. By inverting this relation, a quasi-linear
% approximation is acquired. For the lower aspect ratios (AR<1) this is 
% not the ideal way to go, but for sensity analysis it is a fast method. 

% The following methods exist: 
% 1. Optimization with fmincon                          (often works, but only if optimization settings are tweaked nicely)
% 2. Manual variation of AR, and then interpolation     (Always works if the max AR is chosen big enough. "Beun"-solution, since it takes long...)
% 3. Newton-Raphson optimization                        (Often works, take the max AR big enough. Sometimes ends up with neg AR values in the iteration process. Then updateDFS crashes.
% 4. Interpolation via 1/x approach                     (Fastest method, only requires 3 computations. Not nice for low AR values (AR<1).

% This function combines the above methods, to end up with a fast
% estimateDFS function;

% Nick van den Dungen (2016)

%% Input

disp('Run: DFS fast optimization...')
tic 

% Ranges of Aspect Ratio
ARmin = obj.Controller.getSetting('NacelleAspectRatioMin');
ARmax = obj.Controller.getSetting('NacelleAspectRatioMax');

AR          = [ARmin 2.0 ARmax];                                % [-]       Range of AR: [min value; non-linear limit; max value]
RPM         = obj.Controller.Settings.rpm;                      % [1/min]   Propeller revolutions per minute
Margin      = 1e-2;                                             % [-]       Margin on optimization constraint value
MaxIter     = 10;                                               % [-]       Number of iterations
if isempty(HTailEffectiveness)
    HTeffRef    = obj.Controller.Settings.htaileffectiveness;       % [-]       Reference HorizontalTailEffectiveness
else
    HTeffRef    = HTailEffectiveness;
end
FlightMode  = 'Design';                                         % [-]       For stability reasons, most critical flight phase

FlightConditions.FlightMode = FlightMode;

%% Minimum Point

updateDFS(ARmin);
HTeffDatamin = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions, WingApex);
HTeffmin = HTeffDatamin.HTailEffectiveness;

if HTeffmin<HTeffRef
    disp('Current configuration cannot meet the HTeffRef requirement')
    disp(['AR = ', num2str(min(AR)), ' , RPM = ', num2str(RPM), ' , HTeff = ', num2str(HTeffmin)]);
    FailFlag = true;
else
    FailFlag = false;
end

if ~FailFlag
    
    %% Reference and Max Points
    % Reference point
    AR1 = AR(2);
    updateDFS(AR1);
    HTeffData1 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions, WingApex);
    HTeff1 = HTeffData1.HTailEffectiveness;
    % Max point
    updateDFS(ARmax);
    HTeffDatamax = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions, WingApex);
    HTeffmax = HTeffDatamax.HTailEffectiveness;
    % Normalize the HTeff based on f(x)=1/x
    HTeff = [HTeffmin HTeff1 HTeffmax];

    %% Determine Method

    % Determine method, based on the f(x)=1/x curve
    if HTeff1<HTeffRef
        NewtonFlag = true;
    else
        NewtonFlag = false;
    end

    % Run Interpolation
    if ~NewtonFlag
        estimateDFSInterpolate(obj);
        if round(HTeff3,1)<round(HTeffRef,1)
            % Check if solution is actually valid or not
            disp(['-> Interpolation did not work, AR = ', num2str(AR3), ' RPM = ', num2str(RPM), ' , HTeff = ', num2str(HTeff3)]);
            NewtonFlag = true;
        end
    end

    % Run Newton-Raphson
    if NewtonFlag
       estimateDFSNewton(obj);
    end
    

end
    
%% Method : Interpolation
    function estimateDFSInterpolate(obj)
        disp(' => DFS Interpolation method')
        % Interpolate
        AR = [AR1 ARmax];
        HTeffN = 1./[HTeff1 HTeffmax];
        AR3 = interp1(HTeffN, AR, 1/HTeffRef);
        AR3 = round(AR3,2);
        updateDFS(AR3);
        HTeffData3 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions, WingApex);
        HTeff3 = HTeffData3.HTailEffectiveness;
        % Display
        disp(['AR = ', num2str(AR3), ' RPM = ', num2str(RPM), ' , HTeff = ', num2str(HTeff3)])
    end
    
%% Method : Newton-Raphson   
    function estimateDFSNewton(obj)
        disp(' => DFS Newton-Raphson method')
        % Normalize HTeff with 1/x and the reference value, such that the
        % function can be minimized to zero
        HTeffN  = 1./HTeff - 1/HTeffRef;
        Grads = [];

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
            HTeffData3 = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions, WingApex);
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


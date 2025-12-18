function estimateDuctedFanSystem(obj)
%ESTIMATEDUCTEDFANSYSTEM estimates the optimal sizes of the ducted fan
%system for the DUUC, to ensure that it complies with the tail
%effectiveness constraint. 

%% Optimization Set-Up

disp('Run: DFS optimization running...')
tic

% Design Parameters
AR  = [0.5 15];
RPM = [1200 2000];

% Optimization parameters
x0  = [mean(AR) mean(RPM)];     % Initial design vector
UB  = [max(AR) max(RPM)];       % Upper bounds
LB  = [min(AR) min(RPM)];       % Lower bounds
% x0 = mean(AR);
% UB = max(AR);
% LB = min(AR);
xn  = x0./x0;                   % Normalized design vector 
UBn = UB./x0;                   % Normalized upper bounds
LBn = LB./x0;                   % Normalized lower bounds

FlightMode = 'Design';

FlightConditions.FlightMode = FlightMode;

%% Optimisation for Minimum DFS Volume
options = optimset('Display','iter-detailed','Algorithm','sqp', 'diffmaxchange', 0.5,'diffminchange', 0.1, 'MaxIter', 10, 'TolCon', 1e-2, 'TolFun', 1e-1, 'TolX', 1e-1);
[xn,fval,exitflag,output,lambda] = fmincon(@Objective, xn, [], [], [], [], LBn, UBn, @Nonlcon, options)

    % Objective function
    function [f] = Objective(xn)
        % Update DFS Geometry
        updateDFS(xn); 
        % Determine DFS volume
        Duct        = obj.Aircraft.Parts.Engine1.Nacelle;
        Pylon       = obj.Aircraft.Parts.Engine1.Pylon;
        VolumeDuct  = Duct.getRevProperties.Volume;
        VolumePylon = Pylon.Span*Pylon.Sections(1).area;
        Vtot        = VolumeDuct + VolumePylon;
        % Function to be minimized
        f = Vtot;
    end

    % Constraints function
    function[c, ceq] = Nonlcon(xn)
        % Update DFS Geometry
        updateDFS(xn); 
        % Get reference value
        HTailEffectivenessReference = obj.Controller.getSetting('HTailEffectiveness');
        % Determine current horizontal tail effectiveness
        HTeffData = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions);
        HTailEffectiveness = HTeffData.HTailEffectiveness;
        % Constraints
        Engine  = obj.Aircraft.Parts.Engine1; % Use the first engine for reference
        Fuselage= obj.Aircraft.Parts.Fuselage;
        c1      = (HTailEffectivenessReference - HTailEffectiveness)/HTailEffectiveness;
        % For structural reasons for the pylon, the duct outer diameter
        % cannot be more than the pylon length.
        c2      = (Fuselage.Diameter - Engine.Pylon.Span)/Fuselage.Diameter; 
        c       = [c1 c2];
        ceq     = [];
    end

    % Geometry update function
    function updateDFS(xn)
        % x is normalized value.
        % Get actual values by mutliplying x with x0
        X = xn.*x0;
        AR  = X(1);   
%         RPM = X(2);
        % Update parameters
        obj.Controller.Settings.nacelleaspectratio = AR;
%         obj.Controller.Settings.rpm = RPM;
        % Estimate Engines
        obj.estimateEngines;
        obj.positionEngines;
        obj.estimatePylons;
    end
        
%% Final values
% Get optimal values
X = xn.*x0;
AR  = X(1);
% RPM = X(2);
% Update parameters
% obj.Controller.Settings.rpm = RPM;
obj.Controller.Settings.nacelleaspectratio = AR;
% Estimate Engines
obj.estimateEngines;
obj.positionEngines;
obj.estimatePylons;
% Determine current horizontal tail effectiveness
HTeffData = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions);
HTailEffectiveness = HTeffData.HTailEffectiveness;
toc

obj.Results.lambda  = lambda;
obj.Results.x0      = x0;
obj.Results.xn      = xn;

% disp(['c(1) c(2)            = ', num2str(lambda.ineqnonlin(1)), ' ', num2str(lambda.ineqnonlin(2))]);
disp(['fval                 = ', num2str(fval)])
disp(['AR RPM               = ', num2str(obj.Controller.Settings.nacelleaspectratio), ' ', num2str(obj.Controller.Settings.rpm)]);
disp(['HTailEffectiveness   = ', num2str(HTailEffectiveness)]);

end


function [refinedRoot] = wingRootDesign(obj,Wing,CL)

    %Initiator version of the method developed to estimate the pressure
    %distribution over the root of the wing of a given shape

    %Written by:Marten Sol
    %Delft University of Technology
    %Starting date: 9-6-2015
    
    %Revised by: J.Y. Boersma
    
    fprintf('Starting root design optimization of "%s".\n',Wing.Name)
    
    %% Input
    
    %from settings file
    noOfPointX = obj.Controller.getSetting('NoOfPointChord');
    MaxIter = obj.Controller.getSetting('MaxNoOfIter');
    noOfCSTParam = obj.Controller.getSetting('NoOfCSTParam'); % normal value 10
    DiffMinChange = obj.Controller.getSetting('DiffMinChange'); % normal value 0.02
    Tolx = obj.Controller.getSetting('Tolx'); % normal value 2e-2
   
    % make sure number of CST parameters is even
    if noOfCSTParam < 4
        noOfCSTParam = 4;
        warning('Number of CST parameters lower than 4. Number increased to 4.');
    end
    if mod(noOfCSTParam,2)
        noOfCSTParam = noOfCSTParam+1;
        warning('Desired number of CST parameters is not even. Number increased by 1.');
    end
    
    % Kink/tip airfoil is used as input, since no clean airfoil is present
    % please change to clean input airfoil when available!
    Input = 2;
    
    % Hardcoded parameters
    Constants.fracUD = 0.50; % Up/Down division of root effect components
    Constants.outboardPosition = 0.5;
    Constants.Mach = min(obj.Aircraft.Requirements.CruiseMach,0.5); % Xfoil not robust for higher Mach numbers!
    Constants.alpha0 = 2*pi;
    
    % Constants
    equivalentWing = Wing.equivalentWing;
    Constants.AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
    Constants.SweepQC = equivalentWing.Sweep(0.25);
    Constants.SweepSC = equivalentWing.Sweep(0.5);
    Constants.yc = Wing.Span/2 * Constants.outboardPosition / equivalentWing.RootChord;

    %% Set Airfoils
    
    % Resample starting airfoil
    XfoilMax = 150; % Value obtained from testing manually
    if noOfPointX > XfoilMax
        warning(['Xfoil can only handle <' num2str(2*XfoilMax) ' data points, reducing resampling to ' num2str(XfoilMax) '.'])
        noOfPointX = XfoilMax;
    end
    [Upper,Lower] = Wing.Sections(Input).resampleAirfoil(noOfPointX);
    
    % Normalize
    Chord = max(Upper(end,1));
    Upper = Upper./Chord;
    Lower = Lower./Chord;
    
    % Make airfoil object (also parses Data!)
    Data = [flipud(Upper); Lower]; % include double LE!
    StartAirfoil = Airfoil(obj.Controller,Data);
    
    % Write into x,upper,lower format
    OutboardAirfoil = [StartAirfoil.Upper, StartAirfoil.Lower(:,2)];
    Start.Airfoil = OutboardAirfoil;   
    Constants.X = OutboardAirfoil(:,1);

    %% Calculate spanwise lift distribution

    %run AVL with wing geometry and initial input airfoils
    AVL = obj.runAVL(Wing,CL,Constants.Mach);
    %take outboard cl from AVL data
    Constants.OutboardCl = interp1(AVL.y,AVL.cl,Constants.outboardPosition*Wing.Span/2);
    %take root cl from AVL data
    Constants.rootCl = interp1(AVL.y,AVL.cl,0,'linear','extrap');
    
    %% Estimate 'root effect'
    
    %root effect due to thickness
    Start.DiffCpThickness = obj.diffCpThickness(OutboardAirfoil,Constants.SweepQC);
    %root effect due to lift
    Start.DiffCpLift = obj.diffCpLift(Constants);
    %calculate the root section lift coefficient caused by the lift part
    Start.DiffClLift = trapz(Constants.X,Start.DiffCpLift(:,2)-Start.DiffCpLift(:,3));
    
    %% Calculate starting pressure distribution

    %correct the input section cl of Xfoil for the cl caused by the lift part of the 'root effect'
    Start.ClXfoil = Constants.rootCl - Start.DiffClLift;
    %calculate root pressure distribution using XFoil
    Start.CpXfoil = obj.runXfoil(OutboardAirfoil,Start.ClXfoil,Constants.Mach);
    %calculate outboard pressure distribution using XFoil
    Constants.outboardCp = obj.runXfoil(OutboardAirfoil,Constants.OutboardCl,Constants.Mach);
    

    %% Calculate total pressure distribution

    Start.Cp(:,1) = Start.CpXfoil(:,1);
    Start.Cp(:,2) = Start.CpXfoil(:,2) + Start.DiffCpLift(:,2) + Start.DiffCpThickness(:,2);
    Start.Cp(:,3) = Start.CpXfoil(:,3) + Start.DiffCpLift(:,3) + Start.DiffCpThickness(:,3);

    %% Optimisation function

    %best settings so far (for 8 CST parameters)
    %DiffMinChange 0.02
    %Tolx 1e-2
    
    % Fit CST to given airfoil data as initial guess
    [CSTu,CSTl,Constants.zu,Constants.zl] = StartAirfoil.airfoil2CST(noOfCSTParam/2);
    Constants.CST0 = [CSTu; CSTl];
    X0 = ones(noOfCSTParam,1); % Use normalized design vector
    
    % Constraints matrix to force Cstu > Cstl at all times
    % Of form A*x<=b, or Acon*X <= bcon
    Acon = -[diag(CSTu), diag(CSTl)];
    bcon = zeros(noOfCSTParam/2,1);
    
    % Bounds
    ub = 3*ones(noOfCSTParam,1);
    lb = [zeros(noOfCSTParam/2,1); -ones(noOfCSTParam/2,1)];
    
    options = optimset('Display','off','DiffMinChange',DiffMinChange,'Tolx',Tolx/100,'MaxIter',MaxIter*10);
    [X_Final,~,exitflag] = fmincon(@(X)obj.CpOptimFun(X,Start,Constants),X0,Acon,bcon,[],[],lb,ub,[],options);
    
    if exitflag==0
        obj.showMessage(' Root optimization was limited by number of iterations.')
    end
    
    % Dimensionalize design vector
    CSTFinal = X_Final.*Constants.CST0;
    
    %% Create optimised wing

    % Set root airfoil using CST
    n = length(CSTFinal);
    CSTu = CSTFinal(1:n/2);
    CSTl = CSTFinal(n/2+1:end);
    % Create y values from CST parameters
    y_upper = Airfoil.CST2side(CSTu,Constants.X,Constants.zu);
    y_lower = Airfoil.CST2side(CSTl,Constants.X,Constants.zl);
    Final.Airfoil = [Constants.X,y_upper,y_lower];

    % Root effects
    %root effect due to thickness
    DiffCpThickness = obj.diffCpThickness(Final.Airfoil,Constants.SweepQC);
    %root effect due to lift is the same because of same cl
    %calculate the root section lift coefficient caused by the lift part
    DiffClLift = trapz(Constants.X(:,1),Start.DiffCpLift(:,2)-Start.DiffCpLift(:,3));

    % Calculate simple pressure distribution
    %correct the input section cl of Xfoil for the cl caused by the lift part of the 'root effect'
    ClXfoil = Constants.rootCl - DiffClLift;
    %calculate root pressure distribution using XFoil and get incidence
    [CpXfoil,Final.incidence] = obj.runXfoil(Final.Airfoil,ClXfoil,Constants.Mach);
    %calculate total pressure distribution
    Final.Cp(:,1) = CpXfoil(:,1);
    Final.Cp(:,2) = CpXfoil(:,2) + Start.DiffCpLift(:,2) + DiffCpThickness(:,2);
    Final.Cp(:,3) = CpXfoil(:,3) + Start.DiffCpLift(:,3) + DiffCpThickness(:,3);
    
    
    %% Refine root Thickness-to-Chord ratio based on sweep
    %Calculation is performed in correspondence with root airfoil design method
    
    sweepQC = Wing.Sweeps(0.25);
    if sweepQC(end) < 0
        %method not applied to forward swept wings
        thicknessRatio = 1;
    else
        %See 'Documentation' folder for more details

        %Relation from collected empirical data between outboard
        %(clean) tc and root tc. 
        thicknessRatio = obj.Controller.getSetting('WingRootTcConstant')*sweepQC(end)^2+1;
    end
    
    % refine root tc ratio by multiplying with thickness ratio
    Final.Airfoil(:,2) = Final.Airfoil(:,2)*thicknessRatio;
    Wing.TcRatios(1) = Wing.TcRatios(Input)*thicknessRatio;
    Wing.Orientation(2) = Final.incidence;
   
    %% Return results
    
    refinedRoot = Final.Airfoil;
    obj.plotResults(Start,Final,AVL,Constants,Wing,equivalentWing);
    
end
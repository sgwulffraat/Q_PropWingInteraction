function totalError = CpOptimFun(obj,X,Start,Constants)      

    %% Set root airfoil using CST
    n = length(X);
    CST = X.*Constants.CST0; % Denormalize design vector
    CSTu = CST(1:n/2);
    CSTl = CST(n/2+1:end);
    
    % Create y values from CST parameters
    y_upper = Airfoil.CST2side(CSTu,Constants.X,Constants.zu);
    y_lower = Airfoil.CST2side(CSTl,Constants.X,Constants.zl);

    airfoil = [Constants.X, y_upper, y_lower];

    %% Estimate 'root effect'
    
    %recalculate thickness effect
    DiffCpThickness = obj.diffCpThickness(airfoil,Constants.SweepQC);
    %recalculate Cp distribution
    CpXfoil = obj.runXfoil(airfoil,Start.ClXfoil,Constants.Mach);
    %recalculate Panel Elham (optional)
    %[rootCpXfoil,~] = panelElhamCl(CST,wing.rootClXfoil,wing);

    %recalculate Cp
    Cp(:,1) = CpXfoil(:,1);
    Cp(:,2) = CpXfoil(:,2) + Start.DiffCpLift(:,2) + DiffCpThickness(:,2);
    Cp(:,3) = CpXfoil(:,3) + Start.DiffCpLift(:,3) + DiffCpThickness(:,3);

    %% Compare results at specified points and give error
    ignored = 2; % Points to ignore at edges (numerical error from root effect methods)
    
    errorUp   = abs(Constants.outboardCp(ignored+1:end-ignored,2) - Cp(ignored+1:end-ignored,2)).^2;
    errorDown = abs(Constants.outboardCp(ignored+1:end-ignored,3) - Cp(ignored+1:end-ignored,3)).^2;

    %importance of upper surface compared to lower
    totalError = (5*sum(errorUp) + 5*sum(errorDown))/10;
    
    %% Plot optimization progress
    % uncomment the section below with ctrl+t
    
%     obj.Controller.getFigure(32);
%     clf
%     hold on
%     plot(Cp(:,1),-Cp(:,2),Cp(:,1),-Cp(:,3))
%     plot(Constants.outboardCp(:,1),-Constants.outboardCp(:,2),Constants.outboardCp(:,1),-Constants.outboardCp(:,3))
%     hold off
%     axis([-0.05 1.05 -1 2])
%     pause(0.001)
        
end
function [R,S] = hold(obj,Inputs,S,loiterTime)
%% Initial conditions and settables


dt = 1;                     % seconds
i = S.count(1);
dV_dt = 0;    
dgamma_dt = 0;
S.gamma(i) = 0;
t = 0;
ATM = Atmosphere(S.h(i));
g = ATM.Gravity; 

% Settings
n_Tidle = obj.Controller.getSetting('idlethrustfactor'); % Idle thrust as a percentage of maximum thrust

%% Load parameters
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    Engines = obj.Aircraft.findPart('Engine');
    %dirty fix for hybrid method running conventional aircraft only.
    Tmax = Engines{1}.Thrust*length(Engines);
else
    Tmax = Inputs.WTloadingResults.TotalStaticThrust;
end
Tidle = n_Tidle*Tmax;
Sw = obj.Aircraft.Reference.Area;
y = 1.4;%gas constant
ATM0 = Atmosphere(0);
EngineParts = obj.Aircraft.findPart('Engine',true);
BPR = EngineParts{1}.BypassRatio;

% Create drag polar
CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
CLsLoiter = linspace(0.1,1.1,50)';
CDsLoiter = Inputs.DragModuleHandle.DragPolarClean(CLsLoiter, CG*ones(length(CLsLoiter),1));
LDs = CLsLoiter./CDsLoiter;
[LD,idx] = max(LDs); % maximum L/D
CLloiter = CLsLoiter(idx);
CDloiter = CDsLoiter(idx);
Vloiter = sqrt(2*S.W(i)/(CLloiter*ATM.Density*Sw));


%% Mission iterations
while t < loiterTime
    
    M = S.V(i)/ATM.SpeedOfSound;
    
    % Retrim drag polar every 10 minutes
    n = 10*60/dt;
    if rem(S.count/n,1) == 0
        CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
        CLsLoiter = linspace(0.1,1.1,50)';
        CDsLoiter = Inputs.DragModuleHandle.DragPolarClean(CLsLoiter, CG*ones(length(CLsLoiter),1));
        LDs = CLsLoiter./CDsLoiter;
        [LD,idx] = max(LDs); % maximum L/D
        CLloiter = CLsLoiter(idx);
        CDloiter = CDsLoiter(idx);
        Vloiter = sqrt(2*S.W(i)/(CLloiter*ATM.Density*Sw));
    end
    
    %     CLloiter = sqrt(dragPolar(3)/dragPolar(1)); % maximum L/D
    %     Vloiter = sqrt(2*S.W(i)/(CLloiter*rho*Sw));
    
    % Forces
    if S.V(i) > Vloiter+0.5 % if the speed is larger than the loiter speed, keep thrust idle and slow down
        T = Tidle; 
        L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
        CL = (2*L/(ATM.Density*S.V(i)^2*Sw));
        CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    elseif S.V(i) < Vloiter-0.5 % if the speed is larger than the loiter speed, increase thrust to accelerate
        T = 0.5*Tmax; 
        L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
        CL = (2*L/(ATM.Density*S.V(i)^2*Sw));
        CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    else % hold at loiter speed   
        dt = 10;
        S.V(i) = Vloiter;    
        CL = CLloiter;
        CD = CDloiter;
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
        dV_dt = 0;
    end
    
    % Derivatives
    dgamma_dt = 0;
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    
    if Inputs.Detail == 2
        TSFC = feval(Inputs.SFCf.climb,S.h(i)/1000,M)/(3600*g); % lb/lbfh to kg/Ns
    else
        TSFC = Inputs.engineResults.CruiseSFC/(3600*g); % lb/lbfh to kg/Ns 
    end
    if ~S.fakefuel(end)
        dWfb_dt = TSFC*T*g;
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) + TSFC*T*g*dt;
    end
    
    [dCO2eqCO2_dt,dCO2eqH2O_dt,dCO2eqNOx_dt] = obj.emissions(dWfb_dt/g,S.h(i));
   
    S.t(i+1) = S.t(i)+dt;
    S.h(i+1) = S.h(i)+dh_dt*dt;
    S.R(i+1) = S.R(i)+dR_dt*dt;
    S.V(i+1) = S.V(i)+dV_dt*dt;
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;
    S.gamma(i+1) = S.gamma(i)+dgamma_dt*dt;
    S.count = S.count+1;
    
	S.T(i+1) = T;

%     ATM1  = Atmosphere(S.h(i));
%     Tavail1 = Tmax*(ATM1.Pressure/ATM0.Pressure)*(ATM0.Temperature/ATM1.Temperature)*(1+(y-1)/2*M^2)^(y/(y-1))*(1-0.49*sqrt(M));
%     opt = optimset('Display','off');
    
%     errorFn = @(T_avail) staticThrustConversion(T_avail,'Mach',M,ATM1,BPR) - Tmax;
%     Tavail2 = fsolve(errorFn,Tavail1,opt);
%     S.Tavail1(i+1) = Tavail1;
%     S.Tavail2(i+1) = Tavail2;
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt;
        
    % Check for normal progression of hold
    if S.Wfb(i+1) >= Inputs.FM*g && ~S.fakefuel(end)
        fprintf(' Aircraft is out of fuel during loiter.\n')
        S.fakefuel(end) = 10^-8;
    end
    
    
    i = i+1;
    t = t+dt;
end
       
%% Output
R.count = S.count;
R.t = S.t(i);
R.h = S.h(i);
R.R = S.R(i);
R.V = S.V(i);
R.W = S.W(i);
R.Wfb = S.Wfb(i)+S.fakefuel(i);
R.gamma = S.gamma(i);
R.CO2eqCO2 = S.CO2eqCO2(i);
R.CO2eqH2O = S.CO2eqH2O(i);
R.CO2eqNOx = S.CO2eqNOx(i);

R.T = S.T(i);
% R.Tavail1 = S.Tavail1(i);
% R.Tavail2 = S.Tavail2(i);
end

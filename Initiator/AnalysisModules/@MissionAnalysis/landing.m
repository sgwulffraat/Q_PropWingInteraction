function [R,S] = landing(obj,Inputs,S)
% This function simulates a landing phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 

%% Initial conditions and settables
dt = 0.1;               % iteration time step size in seconds
i = S.count(1);         % Start at count of last flight phase
dgamma_dt = 0;          % constant flight path angle
dV_dt = 0;              % no change in flight velocity in approach
touchdown = false;      % not landed yet
flag = false;           % message flag

% Atmospheric constants
ATM = Atmosphere(0);
g = ATM.Gravity;
rho = ATM.Density;
a = ATM.SpeedOfSound;

ATM0 = Atmosphere(0);
EngineParts = obj.Aircraft.findPart('Engine',true);
BPR = EngineParts{1}.BypassRatio;

% Settings
n_Tidle = obj.Controller.getSetting('idlethrustfactor'); % Idle thrust as a percentage of maximum thrust
n_Trev = obj.Controller.getSetting('reversethrustfactor'); % Reverse thrust as a percentage of maximum thrust
miu_brake = obj.Controller.getSetting('brakecoefficient'); % Brake coefficient
dCL_spoil = obj.Controller.getSetting('dClspoiler'); % Spoiler lift change
dCD_spoil = obj.Controller.getSetting('dCDspoiler'); % Spoiler drag change
if isfield(obj.Aircraft.Requirements,'LandingDistance')
    landingDistance = obj.Aircraft.Requirements.LandingDistance;
else
    landingDistance = inf;
end

%% Load parameters
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    Engines = obj.Aircraft.findPart('Engine');
    %dirty fix for hybrid method running conventional aircraft only.
    Ttakeoff = Engines{1}.Thrust*length(Engines);
else
    Ttakeoff = Inputs.WTloadingResults.TotalStaticThrust;
end
Tidle = n_Tidle*Ttakeoff;
Trev = n_Trev*Ttakeoff;
Sw = obj.Aircraft.Reference.Area; 
b = obj.Aircraft.Reference.Span;

y=1.4; %gas constant

% Create landing CL-alpha curve
% CLs = Inputs.HLD.land_lift_curve.curve.CL;
% alphas = Inputs.HLD.land_lift_curve.curve.alpha;
% CLcurveLand = polyfit(alphas,CLs,3)
CLcurveLand = [  -0.0001   -0.0001    0.1065    1.6472]; % Needs to be updated when HLD works

   
%% Mission iterations
while S.V(i) > 0 || S.h(i) > 0 % run until speed and altitude are zero
    
    M = S.V(i)/a;
    
    % Forces
    if S.h(i) > 0
        L = S.W(i)*cos(S.gamma(i)) + S.W(i)/g*S.V(i)*dgamma_dt;
        CL = 2*L/(rho*S.V(i)^2*Sw);
    else % Switch to lift curve to determine lift force once the aircraft touches down
        alpha = 0; 
        CL = polyval(CLcurveLand,alpha*180/pi); 
        CL = CL *(1+0.2*exp(-4.9*S.h(i)/b));   % Ground effect. From R.J. Schoustra
        L = 0.5*rho*S.V(i)^2*Sw*CL;
        L = L  + dCL_spoil*0.5*rho*S.V(i)^2*Sw;
    end
    CD = Inputs.DragModuleHandle.DragPolarLanding(CL);
    if S.h(i)/b <= 0.1
        CD = CD*(0.48+0.35*S.h(i)/b);    % Ground effect for H/b <= 0.1. From R.J. Schoustra
    else
        CD = CD*(1-(0.84)/(0.064+exp(5.1*S.h(i)/b)));    % Ground effect for H/b > 0.1. From R.J. Schoustra
    end
    D = 0.5*rho*S.V(i)^2*Sw*CD;       
    if S.h(i) == 0 && S.V(i) > 0
        if Trev == 0 % Reverse thrust (if applicable) at touchdown
            T = Tidle;
        else
            T = -Trev;
        end
    else
        T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
    end

% 	ATM  = Atmosphere(S.h(i));
%     Tavail1 = Ttakeoff*(ATM.Pressure/ATM0.Pressure)*(ATM0.Temperature/ATM.Temperature)*(1+(y-1)/2*M^2)^(y/(y-1))*(1-0.49*sqrt(M));
%     opt = optimset('Display','off');
    
%     errorFn = @(T_avail) staticThrustConversion(T_avail,'Mach',M,ATM,BPR) - Ttakeoff;
%     Tavail2 = fsolve(errorFn,Tavail1,opt);

    % Derivatives
    if S.h(i) == 0 % After touch-down
        dt = 0.1; % High gradients, so enforce a detailed solution
        if S.W(i) > L % Gear drag dependent on the force on landing gears
            Ng = S.W(i)-L;
            Dg = miu_brake*Ng; % Ground friction drag  
        else
            Dg = 0;
        end
        D = D + dCD_spoil*0.5*rho*S.V(i)^2*Sw;
        dV_dt = g/S.W(i)*(T-D-S.W(i)*sin(S.gamma(i))-Dg);
    end
    
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    
    if Inputs.Detail == 2 % Switch between simple or altitude/Mach-based SFC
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
    
    % Calculate iteration step
    S.t(i+1) = S.t(i)+dt;
    S.h(i+1) = S.h(i)+dh_dt*dt;
    S.gamma(i+1) = S.gamma(i)+dgamma_dt*dt; 
    if S.h(i) < 0 % Smooth out touchdown
        S.h(i) = 0;
        S.h(i+1) = 0;
        S.gamma(i+1) = 0;
    end
    S.R(i+1) = S.R(i)+dR_dt*dt;
    S.V(i+1) = S.V(i)+dV_dt*dt; 
    if S.V(i+1) < 0 % We're not moonwalking
        S.V(i+1) = 0;
    end
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;      
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt; 
   
    S.T(i+1) = T;
    
%     S.Tavail1(i+1) = Tavail1;
%     S.Tavail2(i+1) = Tavail2;
    
    i = i+1;
    S.count = S.count+1;
    
    % Check for landing distance    
    if ~touchdown && S.h(i)<=0
        touchdown = true;
        R_landed = S.R(i);
    end
    
    if touchdown && S.R(i)-R_landed > landingDistance && ~flag
       fprintf(' Aircraft did not stop before landing distance of %.0fm,',landingDistance)
       flag = true;
    end
end
if flag
    fprintf(' reached %.0fm meters.\n',S.R(end)-R_landed);
end
S.h_optimal(i) = 0; % Allows for plotting of optimal cruise altitude in step climb scenario 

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




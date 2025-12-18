function [R,S] = landingprop(obj,Inputs,S)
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


t0 = S.t(i);

% Atmospheric constants
ATM = Atmosphere(0);
g = ATM.Gravity;
rho = ATM.Density;
% a = ATM.SpeedOfSound;

% Settings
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

MaxTurbopropPower = Inputs.WTloadingResults.TotalPower;

Pidle = n_Tidle*MaxTurbopropPower;
Prev = n_Trev*MaxTurbopropPower;
Sw = obj.Aircraft.Reference.Area; 
b = obj.Aircraft.Reference.Span;

% Create landing CL-alpha curve
% CLs = Inputs.HLD.land_lift_curve.curve.CL;
% alphas = Inputs.HLD.land_lift_curve.curve.alpha;
% CLcurveLand = polyfit(alphas,CLs,3)
CLcurveLand = [  -0.0001   -0.0001    0.1065    1.6472]; % Needs to be updated when HLD works

% % Create landing drag polar
% AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
% CD0Landing = Inputs.performanceResults.CD0Landing;
% eLanding = Inputs.performanceResults.OswaldLanding;
% kLanding = 1/(pi*AR*eLanding);
% 
% [~,a,~,rho] = atmosisa(S.h(i)); % constant altitude, density only needs to be calculated once    
%     
%% Mission iterations
T=S.T(i-1);

while S.V(i) > 0 || S.h(i) > 0 % run until speed and altitude are zero
    
%     M = S.V(i)/a;
    
    %% Propeller Efficiency 
%     Airspeed    = S.V(i);
%     Thrust      = T;
%     Altitude    = S.h(i);
%     [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);
    PropEfficiency = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
%%
    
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
        if Prev == 0 % Reverse thrust (if applicable) at touchdown
            P = Pidle;    
        else
            P = -Prev;   
        end
        T = P*PropEfficiency/S.V(i);
    else
        T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
        P = T * S.V(i) / PropEfficiency;
        if P > MaxTurbopropPower %not more power than max power
            P = MaxTurbopropPower;
        end
    end
    if P<Pidle
        P = Pidle;
        %thrust is not idle thrust, prop can be feathered, but engine is
        %running idle!
    end
    Psetting = abs(P)/MaxTurbopropPower; %because of reverse thrust possibility
      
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
 
    dgamma_dt = 0;
    %beun by nick, removed?, still fishy
    if S.h(i) <0
        BSFC =SFCProp(S.V(i),0,Psetting);
    else
        BSFC =SFCProp(S.V(i),S.h(i),Psetting);
    end
        

    if ~S.fakefuel(end)
        dWfb_dt = abs(g*BSFC*P/(1000*1000*3600));
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) + abs(g*BSFC*P/(1000*1000*3600))*dt;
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
    if S.V(i+1) < 0    
        S.V(i+1) = 0;
    end
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;      
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt; 
    
   
   
    S.count = S.count+1;
    S.T(i)=T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.Pset(i)=Psetting;
    i = i+1;
    
    % Check for landing distance    
    if ~touchdown && S.h(i)<=0
        touchdown = true;
        R_landed = S.R(i);
    end
    
    if touchdown && S.R(i)-R_landed > landingDistance && ~flag
       fprintf(' Aircraft did not stop before landing distance of %.0fm,',landingDistance)
       flag = true;
    end
    
    if S.t(i) > t0+60
        break       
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


end




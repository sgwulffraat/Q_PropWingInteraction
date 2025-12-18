function [R,S] = holdprop(obj,Inputs,S,loiterTime)

%% Initial conditions and settables


dt = 1;                     % seconds
i = S.count(1);
dV_dt = 0;    
dgamma_dt = 0;
S.gamma(i) = 0;
t = 0;
ATM = Atmosphere(S.h(i));
g = ATM.Gravity;
rho = ATM.Density;
%a = ATM.SpeedOfSound;

% Settings
n_Tidle = obj.Controller.getSetting('idlethrustfactor'); % Idle thrust as a percentage of maximum thrust

%% Load parameters
%contains lot's of beun by nick... be careful
EAS = S.V(i) * sqrt(rho/1.225);
Pmax = Inputs.WTloadingResults.TotalPower*PMaxProp(EAS,S.h(i));
   
Pidle = n_Tidle*Pmax;
Sw = obj.Aircraft.Reference.Area;

% Create drag polar
CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
CLsLoiter = linspace(0.1,1.1,50)';
CDsLoiter = Inputs.DragModuleHandle.DragPolarClean(CLsLoiter, CG*ones(length(CLsLoiter),1));
LDs = CLsLoiter./CDsLoiter;
[~,idx] = max(LDs); % maximum L/D
CLloiter = CLsLoiter(idx);
CDloiter = CDsLoiter(idx);
Vloiter = sqrt(2*S.W(i)/(CLloiter*ATM.Density*Sw));



%% Mission iterations
T=S.T(i-1);
while t < loiterTime
    
%     M = S.V(i)/ATM.SpeedOfSound;
    
    
    %% Propeller Efficiency 
%     Airspeed    = S.V(i);
%     Thrust      = T;
%     Altitude    = S.h(i);
%     [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);
    PropEfficiency = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
%%
    
  % Retrim drag polar every 10 minutes
    n = 10*60/dt;
    if rem(S.count/n,1) == 0
        CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
        CLsLoiter = linspace(0.1,1.1,50)';
        CDsLoiter = Inputs.DragModuleHandle.DragPolarClean(CLsLoiter, CG*ones(length(CLsLoiter),1));
        LDs = CLsLoiter./CDsLoiter;
        [~,idx] = max(LDs); % maximum L/D
        CLloiter = CLsLoiter(idx);
        CDloiter = CDsLoiter(idx);
        Vloiter = sqrt(2*S.W(i)/(CLloiter*ATM.Density*Sw));
    end
    
    %     CLloiter = sqrt(dragPolar(3)/dragPolar(1)); % maximum L/D
    %     Vloiter = sqrt(2*S.W(i)/(CLloiter*rho*Sw));
    
    % Forces
    if S.V(i) > Vloiter+0.5 % if the speed is larger than the loiter speed, keep thrust idle and slow down
        P = Pidle; 
        T = (P * PropEfficiency) / S.V(i);
        L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
        CL = (2*L/(ATM.Density*S.V(i)^2*Sw));
        CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    elseif S.V(i) < Vloiter-0.5 % if the speed is smaller than the loiter speed, increase thrust to accelerate
        P = 0.5*Pmax; 
        T = (P * PropEfficiency) / S.V(i);
        L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
        CL = (2*L/(ATM.Density*S.V(i)^2*Sw));
        CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    else % hold at loiter speed   
        dt = 10;
        S.V(i) = Vloiter;    
        %CL = CLloiter;
        CD = CDloiter;
        D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
        T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
        P = T * S.V(i) / PropEfficiency;
        dV_dt = 0;
    end
    if P == Pidle
        Psetting = n_Tidle;
    else
    if P<Pidle
        P = Pidle;
        %thrust is not idle thrust, prop can be feathered, but engine is
        %running idle!
    end
                    
    Psetting = P/Pmax;
        
    end
    % Derivatives
    dgamma_dt = 0;
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));


    if Inputs.Detail == 2 % Switch beWPeen simple or altitude/Mach-based SFC
            BSFC =SFCProp(EAS,S.h(i),Psetting);
    else
            BSFC = Inputs.engineResults.CruiseBSFC; %gram/kWh
    end
      
    
    if ~S.fakefuel(end)
        dWfb_dt =  g*BSFC*P/(1000*1000*3600);
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) +  g*BSFC*P/(1000*1000*3600)*dt;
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
    
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt; 
    
    S.T(i)=T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.Pset(i)=Psetting;
    
    % Check for normal progression of hold
    if S.Wfb(i+1) >= Inputs.FM*g
        warning('Aircraft is out of fuel during loiter!')
%         obj.plotMission(S,Inputs);
      %  keyboard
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

end
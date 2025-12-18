function [R,S] = landingprop(obj,Inputs,S)
% This function simulates a landing phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 

% Modified by : Nick van den Dungen (2016)

%% Initial conditions and settables
dt = 0.1;    % iteration time step size in seconds
g = 9.80665;
i = S.count(1); % Continue the count from last flight phase, mainly important for plotting specific section of the mission
t0 = S.t(i);
dgamma_dt = 0;
dV_dt = 0;

% Settings
n_Tidle = obj.Controller.getSetting('idlethrustfactor'); % Idle thrust as a percentage of maximum thrust
n_Trev = obj.Controller.getSetting('reversethrustfactor'); % Reverse thrust as a percentage of maximum thrust
miu_brake = obj.Controller.getSetting('brakecoefficient'); % Brake coefficient
dCD_lg = obj.Controller.getSetting('dCDlandinggear');  % Landing gear drag increase
dCL_spoil = obj.Controller.getSetting('dClspoiler'); % Spoiler lift change
dCD_spoil = obj.Controller.getSetting('dCDspoiler'); % Spoiler drag change

%hybrid aircraft
BatMassIncrease = obj.Controller.getSetting('BatMassIncrease');

if Inputs.AltMode == false
LSplit =  obj.Controller.getSetting('LandingSplit');
else
     EnginePower=obj.Controller.getSetting('EnginePower');
end
ElecEfficiency = obj.Controller.getSetting('ElecEfficiency');
BatEfficiency = obj.Controller.getSetting('BatEfficiency');
BatEnergyDensity = obj.Controller.getSetting('BatEnergyDensity');

OverallEff = BatEfficiency * ElecEfficiency; %efficiency from shaft to battery

%% Load parameters
if Inputs.AltMode == false
    MaxTurbopropPower = max(S.TurbPower);
else
    MaxTurbopropPower = obj.Controller.getSetting('EnginePower');
end
Pidle = n_Tidle*MaxTurbopropPower;
Prev = n_Trev*MaxTurbopropPower;
Sw = obj.Aircraft.Reference.Area; 
b = obj.Aircraft.Reference.Span;

% Create landing CL-alpha curve
% CLs = Inputs.HLD.land_lift_curve.curve.CL;
% alphas = Inputs.HLD.land_lift_curve.curve.alpha;
% CLcurveLand = polyfit(alphas,CLs,3)
CLcurveLand = [  -0.0001   -0.0001    0.1065    1.6472]; % Needs to be updated when HLD works

% Create landing drag polar
AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
CD0Landing = Inputs.performanceResults.CD0Landing;
eLanding = Inputs.performanceResults.OswaldLanding;
kLanding = 1/(pi*AR*eLanding);

[~,a,~,rho] = atmosisa(S.h(i)); % constant altitude, density only needs to be calculated once    
    
%% Mission iterations
T=S.T(i-1);

while S.V(i) > 0 || S.h(i) > 0 % run until speed and altitude are zero
    
    M = S.V(i)/a;
    %% Propeller Efficiency 
    Airspeed    = S.V(i);
    Thrust      = T;
    Altitude    = S.h(i);
    [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);

%%     
    % Forces
    if S.h(i) > 0
        L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
        CL = (2*L/(rho*S.V(i)^2*Sw));
    else % Switch to lift curve to determine lift force once the aircraft touches down
        alpha = 0; 
        CL = polyval(CLcurveLand,alpha*180/pi); 
        CL = CL *(1+0.2*exp(-4.9*S.h(i)/b));   % Ground effect. From R.J. Schoustra
        L = 0.5*rho*S.V(i)^2*Sw*CL;
        L = L  + dCL_spoil*0.5*rho*S.V(i)^2*Sw;
    end
    CD = CD0Landing + kLanding*CL^2;
    CD = CD + dCD_lg; % Landing gear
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
    end

    % Derivatives
    if S.h(i) == 0 
        dt = 1;
        if S.W(i) > L % Gear drag dependent on the forcce on landing gears
            Ng = S.W(i)-L;
            Dg = miu_brake*Ng; % Ground friction drag  
        else
            Dg = 0;
        end
        D = D + dCD_spoil*0.5*rho*S.V(i)^2*Sw;
        dV_dt = g/S.W(i)*(T-D-S.W(i)*sin(S.gamma(i))-Dg);
        dh_dt = 0;
    else
        dV_dt = 0;

    end
    dgamma_dt = 0;
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    EAS = S.V(i) * sqrt(rho/1.225);
        
    if P<Pidle
        ShaftPower=Pidle;
    else
        ShaftPower = P;
    end
    
        if EAS<1
            EAS = 1;
        end
        if S.h(i)<1
            h=1;
        else
            h=S.h(i);
        end
   
    
    %battery weight calculation
    
    if Inputs.AltMode == false
        
        TurboPropPower = ShaftPower*LSplit;
        if TurboPropPower < Pidle
            TurboPropPower = Pidle;
       
        end
        MaxTurbopropPower = max(S.TurbPower);
        if TurboPropPower > MaxTurbopropPower
            TurboPropPower = MaxTurbopropPower;
        end
        Psetting = TurboPropPower/MaxTurbopropPower;
        BSFC =SFCProp(EAS,h,Psetting);

        dWfb_dt = abs(g*BSFC*TurboPropPower/(1000*1000*3600));
        MotorPower = ShaftPower - TurboPropPower;
        Batterypower = MotorPower/OverallEff; %W
        dBE_dt = Batterypower * 1/3600; %battery energy [Wh]
        dBM_dt = dBE_dt/BatEnergyDensity;
        S.Split(i)=LSplit;

    else
        TurboPropPower = ShaftPower;

        MaxTurbopropPower = max(S.TurbPower);
        if TurboPropPower > MaxTurbopropPower
            TurboPropPower = MaxTurbopropPower;
        end
        Psetting = TurboPropPower/max(S.TurbPower);
        BSFC =SFCProp(EAS,h,Psetting);
    
        dWfb_dt = g*BSFC*TurboPropPower/(1000*1000*3600);
        MotorPower = ShaftPower-TurboPropPower;
        Batterypower = MotorPower/OverallEff;
        dBE_dt = Batterypower * 1/3600; %battery energy [Wh]
        if S.BE(i)>= max(S.BE) && dBE_dt > 0
            dBM_dt = dBE_dt/BatEnergyDensity;
        else
            dBM_dt = 0;
        end
    end

    dW_dt = -dWfb_dt+dBE_dt*BatMassIncrease*g; 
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
    
    S.BE(i+1) = S.BE(i) + dBE_dt*dt;
    S.BM(i+1) = S.BM(i) + dBM_dt*dt;
   
    S.count = S.count+1;
    S.MotorPower(i)=MotorPower;
    S.ShaftPower(i)=ShaftPower;
    S.TurbPower(i)=TurboPropPower;
    S.MotorEnergy(i)=MotorPower*dt;
    S.ShaftEnergy(i)=ShaftPower*dt;
    S.TurbEnergy(i) = TurboPropPower*dt;
    S.T(i)=T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.Pset(i)=Psetting;
    i = i+1;
    if S.t(i) > t0+60
        S.h(i)
        S.V(i)
        S.gamma(i)
        L
        break
        
    end
    
end

S.h_optimal(i) = 0; % Allows for plotting of optimal cruise altitude in step climb scenario 

%% Output
R.count = S.count;
R.t = S.t(i);
R.h = S.h(i);
R.R = S.R(i);
R.V = S.V(i);
R.W = S.W(i);
R.Wfb = S.Wfb(i);
R.gamma = S.gamma(i);
R.CO2eqCO2 = S.CO2eqCO2(i);
R.CO2eqH2O = S.CO2eqH2O(i);
R.CO2eqNOx = S.CO2eqNOx(i);
R.BE=S.BE(i);
R.BM=S.BM(i);

end




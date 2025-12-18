function [R,S] = descentprop(obj,Inputs,S,endaltitude)
% This function simulates a descent phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 
% endAltitude = Altitude the aircraft descends to [m]

%% Initial conditions and settables
g = Atmosphere(Inputs.CruiseAltitude/2).Gravity; % halfway altitude
i = S.count(1); % Continue the count from last flight phase, mainly important for plotting specific section of the mission

dgamma_dt = 0;
dV_dt = 0; 
switch1 = 0; % Smooth out transitions to next phases of descent
switch2 = 0;

% Settings
n_Tidle = obj.Controller.getSetting('idlethrustfactor'); % Idle thrust as a percentage of maximum thrust
% dCD_lg = obj.Controller.getSetting('dCDlandinggear');  % Landing gear drag increase
DescentPower = obj.Controller.getSetting('descentpowerfactor'); % Percentage of 'excess power' (negative in this case) that used to descent versus descelerate 

%% Load parameters

Pmax = Inputs.WTloadingResults.TotalPower;

Sw = obj.Aircraft.Reference.Area;
% MTOM = Inputs.weightResults.MTOMMission.MTOM;

% Create clean drag polar
CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);


% % Create landing drag polar
% AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
% CD0Landing = Inputs.performanceResults.CD0Landing;
% eLanding = Inputs.performanceResults.OswaldLanding;
% kLanding = 1/(pi*AR*eLanding);

% Calculate approach speed
[~,~,~,rho0] = atmosisa(0);
CLmaxLanding = obj.Aircraft.PerformanceParameters.CLmaxLanding;
Vstall = sqrt(2*Inputs.TOM*g/(rho0*Sw*CLmaxLanding));
Vapp = 1.3 * Vstall;

% EngineParts = obj.Aircraft.findPart('Engine');
% Nen = length(EngineParts);                                                  % Number of engines (-)

%% Mission iterations


T=S.T(end);  

Psetting = n_Tidle;

while S.h(i) > endaltitude % run until input altitude is reached
    
    % iteration time step size in seconds      
    if S.h(i) < ft2m(2000)+1 % step size is reduced in the more dynamic part of the descent to increase accuracy
        dt = 1;                   
    else 
        dt = 5;
    end
    [~,~,~,rho] = atmosisa(S.h(i));
%     M = S.V(i)/a;
    EAS = S.V(i) * sqrt(rho/1.225);
        
    Praw = PMaxProp(EAS,S.h(i))*Pmax;

    Pidle = n_Tidle*Praw;
    
    
    %% Propeller Efficiency 
%     Airspeed    = S.V(i);
%     Thrust      = T;
%     Altitude    = S.h(i);
%     [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);
    PropEfficiency = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
    %%
    % Forces
    T = Pidle*PropEfficiency/S.V(i); % Engines idle    
    L = S.W(i)*cos(S.gamma(i))+S.W(i)/g*S.V(i)*dgamma_dt;
    CL = (2*L/(rho*S.V(i)^2*Sw));
    CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
    if S.h(i) < ft2m(2000) % extend landing flaps configuration and landing gear at 2,000 ft
        CD = Inputs.DragModuleHandle.DragPolarLanding(CL);
    end
    D = 0.5*rho*S.V(i)^2*Sw*CD;
    
    
   % Derivatives
   %from ATR ECO flight manual, flying slower is better!
    % if the speed is higher than 200 CAS, slow down while descending 
    if S.h(i) > ft2m(10000) && S.V(i) > CAS2TAS(kts2ms(200),S.h(i))+0.2 && switch1 == 0 
        S.gamma(i) = asin(((T-D)/S.W(i))*DescentPower);   
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    % if the speed is lower than 200 CAS at the end of cruise, keep the speed constant and descent until the relative airspeed has caught up
    elseif S.h(i) > ft2m(10000) && S.V(i) < CAS2TAS(kts2ms(200),S.h(i))-0.2 && switch1 == 0
        dV_dt = 0;
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/g); 
    % thrust at idle, descend at constant (200) CAS, descent rate based on excess power
    elseif S.h(i) > ft2m(10000)
        switch1 = 1;
        V = CAS2TAS(kts2ms(200),S.h(i));
        dV_dt = (V-S.V(i))/dt;
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/g); 
    % if 10,000 ft is reached but the aircraft is flying faster than 200 CAS, level out and slow down to 200 CAS
    elseif S.h(i) > ft2m(2000) && S.V(i) > CAS2TAS(kts2ms(200),S.h(i))+3
        S.gamma(i) = 0;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    % if already flying at loiter speed, descent with 3 degree glide slope
    elseif S.h(i) > ft2m(2000) && S.V(i) < CAS2TAS(kts2ms(200),S.h(i))
        switch2 = 1;
        S.gamma(i) = -3*pi()/180;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    % descend to 2,000 feet at 200 knots CAS 
    elseif S.h(i) > ft2m(2000)
        V = CAS2TAS(kts2ms(200),S.h(i));
        dV_dt = (V-S.V(i))/dt;
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/g);
    % at 2,000 feet, slow down to 120 knots CAS while staying level
    elseif S.V(i) > CAS2TAS(kts2ms(120),S.h(i))+1 && (switch2 == 0)
        S.gamma(i) = 0;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    % descent at a glide slope of 3 degrees and slow down to approach speed
    elseif S.h(i) > 15 && S.V(i) > Vapp+0.5
        switch2 = 1;
        S.gamma(i) = -3*pi()/180;
        dV_dt = g*((T-D)/S.W(i)-sin(S.gamma(i)));
    % descend to screen height at glide slope and approach speed
    elseif S.h(i) > 15
        V = Vapp;
        dV_dt = (V-S.V(i))/dt;
        S.gamma(i) = -3*pi()/180;
        T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
    end  
    dgamma_dt = 0;
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    

    if Inputs.Detail == 2 % Switch beWPeen simple or altitude/Mach-based SFC
            BSFC =SFCProp(EAS,S.h(i),Psetting);
    else
            BSFC = Inputs.engineResults.CruiseBSFC; %gram/kWh
    end
    
    if ~S.fakefuel(end)
        dWfb_dt = g*BSFC*Pidle/(1000*1000*3600);
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) + g*BSFC*Pidle/(1000*1000*3600);
    end
    
   
    [dCO2eqCO2_dt,dCO2eqH2O_dt,dCO2eqNOx_dt] = obj.emissions(dWfb_dt/g,S.h(i));
    
    % Calculate iteration step
    S.t(i+1) = S.t(i)+dt;
    S.h(i+1) = S.h(i)+dh_dt*dt;
    S.R(i+1) = S.R(i)+dR_dt*dt;
    S.V(i+1) = S.V(i)+dV_dt*dt;
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;
    S.gamma(i+1) = S.gamma(i)+dgamma_dt*dt;   
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt; 
    
    
    S.count = S.count+1;
    S.T(i)=T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.Pset(i)=Psetting;
    S.MaxTurbopropPower(i)=Praw;
    
    % Check for normal progression of descent
    if S.Wfb(i+1) >= Inputs.FM*g
        warning('Aircraft is out of fuel during descent!')
%         obj.plotMission(S,Inputs);
        %keyboard
    end

    i = i+1;

    
end

%% Output
R.count = S.count;
R.Thrustenddescent=S.T(i-1);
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



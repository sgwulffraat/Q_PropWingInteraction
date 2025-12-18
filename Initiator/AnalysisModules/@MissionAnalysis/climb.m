function [R,S] = climb(obj,Inputs,S,cruiseAltitude,V2,cruiseScenario)
% This function simulates a climb phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 
% cruiseAltitude = Altitude the aircraft climbs to [m]
% V2 = V2 speed, required for initial climb-out limits [m/s]

%% Initial conditions and settables
ATM0 = Atmosphere(0);
ATMcr = Atmosphere(obj.Aircraft.Requirements.Altitude);
i = S.count(1); % Continue the count from last flight phase, mainly important for plotting specific section of the mission
dgamma_dt = 0;
switch1 = 0; % Smooth out transitions to next phases of climb
switch2 = 0;
switch3 = 0;
y = 1.4; % gas constant

% Settings
MaxContPowerSetting = obj.Controller.getSetting('MaxContPowerSetting');
n_Tclimb = obj.Controller.getSetting('climbthrustfactor'); % Climb thrust percentage of max thrust
ClimbPower = obj.Controller.getSetting('climbpowerfactor'); % Percentage of excess power that used to climb versus accelerate to cruise speed
retriminterval = obj.Controller.getSetting('retriminterval'); % Every x minutes the drag polar is recalculated based on the CG shift due to fuel burn
n_Tclimb = 1;

%% Load parameters
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    Engines = obj.Aircraft.findPart('Engine');
    %dirty fix for hybrid method running conventional aircraft only.
    Tmax = Engines{1}.Thrust*length(Engines);
else
    Tmax = Inputs.WTloadingResults.TotalStaticThrust;
end
Sw = obj.Aircraft.Reference.Area;
Mcr = obj.Aircraft.Requirements.CruiseMach;
Vcr = Mcr*ATMcr.SpeedOfSound;
Vclimbinitial = V2+kts2ms(10); % Initial climbout speed V2 + 10 kts
EngineParts = obj.Aircraft.findPart('Engine',true);
BPR = EngineParts{1}.BypassRatio;

%% Start-of-cruise altitude
% Determine start-of-cruise altitude based on cruise scenario
% For non-constant altitude cruise flight, start-of-cruise
% has to be lowered.

% Precompute density
h_isa = linspace(0,20000,20001);
[~,~,~,rho_isa] = atmosisa(h_isa);

if cruiseScenario > 1
    MidAltitude = cruiseAltitude;
    MidWeight = sqrt(S.W(i)*(S.W(i)-Inputs.FM*ATMcr.Gravity));
    MidRho = Atmosphere(MidAltitude).Density;
    StartRho = MidRho * (S.W(i)/MidWeight);
    cruiseAltitude = interp1(rho_isa,h_isa,StartRho);
end

% Begin CG
CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/ATM0.Gravity);


%% Mission iterations
while S.h(i) < cruiseAltitude || S.V(i) < Vcr % climb until cruise altitude is reached
       
    % iteration time step size in seconds      
    if S.h(i) < 200
        dt = 0.1;                   
    elseif S.h(i) < ft2m(10000)+1 % step size is increased after a relatively steady state has been reached to reduce computation time
        dt = 1; 
    else 
        dt = 5;
    end
    
    % Retrim drag polar at intervals
    n = retriminterval*60/dt;
    if rem(S.count/n,1) == 0
        CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/ATM0.Gravity);
    end
    
    [Temp,a,P,rho] = atmosisa(S.h(i)); 
    M = S.V(i)/a;
    
    % Calculates the limit speed during the climb, whichever is lower
    Vlimit = CAS2TAS(Vcr*0.9,S.h(i)); 
    if Mcr*a < Vlimit 
        Vlimit = Mcr*a; 
    end
        
    % Forces
    if S.h(i) < ft2m(1500)  % switch to climb thrust after reaching 1,500 feet
        Traw = Tmax; 
    else
        Traw = Tmax*n_Tclimb;
    end
    T = Traw*(P/ATM0.Pressure)*(ATM0.Temperature/Temp)*(1+(y-1)/2*M^2)^(y/(y-1))*(1-0.49*sqrt(M)); % Adjust thrust for atmosphere differences with sea level and Mach\
    % Source: Minimum-Fuel Cruise at Constant Altitude with Fixed Arrival Time, Franco et. al.
    
%     Tavail1 = Tmax*(P/ATM0.Pressure)*(ATM0.Temperature/Temp)*(1+(y-1)/2*M^2)^(y/(y-1))*(1-0.49*sqrt(M));
%     ATM  = Atmosphere(S.h(i));
%     opt = optimset('Display','off');
    
%     errorFn = @(T_avail) staticThrustConversion(T_avail,'Mach',Mcr,ATM,BPR) - Tmax;
%     Tavail2 = fsolve(errorFn,Tavail1,opt);
    
    L = S.W(i)*cos(S.gamma(i))+S.W(i)/ATM0.Gravity*S.V(i)*dgamma_dt;
    CL = (2*L/(rho*S.V(i)^2*Sw));
    if S.h(i) < ft2m(3000)  % Take-off flaps configuration until 3,000 feet
        if CL > obj.Aircraft.PerformanceParameters.CLmaxTakeOff % stall check
            CL = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
            L = CL*rho/2*S.V(i)^2*Sw;
        end
        CD = Inputs.DragModuleHandle.DragPolarTakeoff(CL);
    else % Clean configuration
        if CL > Inputs.CLmaxResults.CLmax % stall check
            CL = Inputs.CLmaxResults.CLmax;
            L = CL*rho/2*S.V(i)^2*Sw;
        end
        CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
    end
    D = 0.5*rho*S.V(i)^2*Sw*CD;
    CLstore(i) = CL;
    % Derivatives
    if S.h(i) < ft2m(3000) && S.V(i) < CAS2TAS(Vclimbinitial,S.h(i))-0.2  && (switch1 == 0)
        dV_dt = ATM0.Gravity/S.W(i)*(T-D-S.W(i)*sin(S.gamma(i)));
        dgamma_dt = ATM0.Gravity/(S.W(i)*S.V(i)) * (L-S.W(i)*cos(S.gamma(i)));
    elseif S.h(i) < ft2m(3000) % climb with V2+10 knots below 3,000 feet
        dt = 1;
        switch1 = 1;
        V = CAS2TAS(Vclimbinitial,S.h(i));
        if V < S.V(i) % If current speed is higher than the assumed initial speed, maintain current speed
            V = S.V(i);
        end
        dV_dt = (V-S.V(i))/dt;
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/ATM0.Gravity);
        dgamma_dt = 0;      
    elseif S.h(i) < ft2m(10000) && S.V(i) < CAS2TAS(kts2ms(250),S.h(i))-0.2 && (switch2 == 0) % accelerate to 250 knots CAS while climbing
        S.gamma(i) = asin(((T-D)/S.W(i))*ClimbPower);   
        dgamma_dt = 0;
        dV_dt = ATM0.Gravity*((T-D)/S.W(i)-sin(S.gamma(i)));
    elseif S.h(i) < ft2m(10000) % climb at 250 CAS below 10,000 feet
        switch2 = 1;    
        V = CAS2TAS(kts2ms(250),S.h(i));
        dV_dt = (V-S.V(i))/dt;
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/ATM0.Gravity);
        dgamma_dt = 0;
    elseif S.h(i) < cruiseAltitude  && S.V(i) < Vlimit-0.1 && (switch3 == 0)% accelerate to cruise speed while climbing
        S.gamma(i) = asin((T-D)/S.W(i)*ClimbPower);
        dgamma_dt = 0;
        dV_dt = ATM0.Gravity*((T-D)/S.W(i)-sin(S.gamma(i)));
    elseif S.h(i) < cruiseAltitude % climb at constant mach or CAS limit
        switch3 = 1;
        V = Vlimit;
        dV_dt = (V-S.V(i))/dt;        
        S.gamma(i) = asin((T-D)/S.W(i)-dV_dt/ATM0.Gravity);
        dgamma_dt = 0;
    elseif S.V(i) < Vcr % if not at cruise speed at the end of climb, accelerate
        switch3 = 1;
        S.gamma(i) = 0;
        dV_dt = ATM0.Gravity*((T-D)/S.W(i)-sin(S.gamma(i))); 
        dgamma_dt = 0;
    end          
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    if Inputs.Detail == 2 % Switch between simple or altitude/Mach-based SFC
        TSFC = feval(Inputs.SFCf.climb,S.h(i)/1000,M)/(3600*ATM0.Gravity); % lb/lbfh to kg/Ns
    else
        TSFC = Inputs.engineResults.CruiseSFC/(3600*ATM0.Gravity); % lb/lbfh to kg/Ns 
    end
    
    if ~S.fakefuel(end)
        dWfb_dt = TSFC*T*ATM0.Gravity;
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) + TSFC*T*ATM0.Gravity*dt;
    end
    [dCO2eqCO2_dt,dCO2eqH2O_dt,dCO2eqNOx_dt] = obj.emissions(dWfb_dt/ATM0.Gravity,S.h(i));
    
    % Calculate iteration step
    S.t(i+1) = S.t(i)+dt;
    S.h(i+1) = S.h(i)+dh_dt*dt;
    if S.h(i+1) < 0
        S.h(i+1) = 0;
    end
    S.R(i+1) = S.R(i)+dR_dt*dt;
    S.V(i+1) = S.V(i)+dV_dt*dt;
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;
    S.gamma(i+1) = S.gamma(i)+dgamma_dt*dt;
    
    S.T(i+1) = T;
%     S.Tavail1(i+1) = Tavail1;
%     S.Tavail2(i+1) = Tavail2;

    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt;
    
    % Check for normal progression of climb
    if S.gamma(end) < deg2rad(0.01) && T-D < D/100
        warning('Aircraft unable to climb! \nChange ClimbPower setting to fly slower at higher CL/CD ratios.')
        obj.plotMission(S,Inputs);
%        keyboard
    elseif S.Wfb(end) >= Inputs.FM*ATMcr.Gravity && ~S.fakefuel(end)
        fprintf(' Aircraft ran out of fuel during climb.\n')
        S.fakefuel(end) = 10^-8;
    elseif isnan(S.h(end))
        keyboard
    end
    
    i = i+1;
    S.count = S.count+1;
   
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




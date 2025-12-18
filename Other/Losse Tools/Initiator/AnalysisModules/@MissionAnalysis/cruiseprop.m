function [R,S] = cruiseprop(obj,Inputs,S,Range,FuelMass,cruiseScenario,climbInterval,mode,FuelFraction)
% This function simulates a cruise phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 
% Range = [m]
% MissionFuel = [kg]
% cruiseScenario = Selects step climb, cruise climb or constant altitude [1,2 or 3]
% climbInterval = Sets the step climb size [1000ft, 2000ft or 4000ft are used in practice]
% extensionTime = Can be used to calculate the reserve fuel required for an extra amount of cruise time [sec]

%% Initial conditions and settables
% Cruise Scenario's
% 1 constant altitude
% 2 constant speed (cruise climb)
% 3 step climb
%cruiseScenario = 1;

dt = 10;  % iteration time step size in seconds
g = Atmosphere(Inputs.CruiseAltitude).Gravity;
RoCstep = obj.Controller.getSetting('stepclimbrate'); % ft/min
retriminterval = obj.Controller.getSetting('retriminterval'); % Every x minutes the drag polar is recalculated based on the CG shift due to fuel burn
Sw = obj.Aircraft.Reference.Area;
Mcr = Inputs.CruiseMach;

i = S.count(1); % Continue the count from last flight phase, mainly important for plotting specific section of the mission
CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
rho_init = Atmosphere(S.h(i)).Density;
W_init = S.W(i);
stepclimbswitch = 0;
hstep = 0;
dV_dt = 0;
S.gamma(i) = 0;

% EngineParts = obj.Aircraft.findPart('Engine');
% Nen = length(EngineParts);                                                  % Number of engines (-)

%% Precompute density
h_isa = linspace(0,20000,201);
[~,~,~,rho_isa] = atmosisa(h_isa);

%% Stopping criteria

% Range stopping criteria
% Evaluate expected end-of-cruise conditions
W_fb = S.W(i) * FuelFraction;
W_end = S.W(i) - W_fb;
% Determine altitude at end of cruise
if cruiseScenario == 1 % constant altitude
    h_end = S.h(i);
else
     rho_end = W_end/(W_init/rho_init);
    
    h_end = interp1(rho_isa,h_isa,rho_end);
end
[~,a] = atmosisa(h_end);



% Setup a test State
Stest.count(1) = 1;
Stest.t(1) = 0;
Stest.V(1) = Mcr*a;
Stest.h(1) = h_end;
Stest.R(1) = 0;
Stest.W(1) = S.W(i)-W_fb;
Stest.Wfb(1) = W_fb;
Stest.gamma(1) = 0;
Stest.CO2eqCO2(1) = 0;
Stest.CO2eqH2O(1) = 0;
Stest.CO2eqNOx(1) = 0;
Stest.fakefuel(1) = 0;

Stest.T(1) = S.T(end);
Stest.Drag(1)=S.Drag(end);
Stest.eff(1)=S.eff(end);
Stest.BSFC(1)=S.BSFC(end);
Stest.Pset(1)=S.Pset(end);
Stest.MaxTurbopropPower(1)= Inputs.WTloadingResults.TotalPower;
% [MaxTurboPropPower, ~] = getMotorPower(obj, Stest.h(1), Stest.V(1), [], obj.Controller.getSetting('MotorPowerMethod'));
%MH: correct for number of engines
% Stest.MaxTurboPropPower(1) = MaxTurboPropPower*Nen;      
Stest.flag = 1;

% Evaluate descent and subtract obtained range
Rtest = descentprop(obj,Inputs,Stest,15);   %%ATTENTION NOT YET PROP, CORRECT MISTAKE 
LimitRange = Range-Rtest.R(end)/1000;


% Fuel stopping criteria 
% Reduce fuel mass with reserve fuel
W_fbDescent =  (Rtest.Wfb - W_fb);
CruiseFuel = FuelMass*g -W_fbDescent;

if strcmpi(mode,'Fuel') % run until the aircraft has burnt a certain cruise fuel
    LimitRange = inf;
elseif strcmpi(mode,'Range') % run until the aircraft has cruised a certain range
    CruiseFuel = inf;
end


%% Mission iterations
while S.R(i)/1000 < LimitRange && S.Wfb(i) < CruiseFuel  % cruise until a range is reached, an amount of fuel is burned
    
    % Retrim drag polar every 10 minutes
    n = retriminterval*60/dt;
    if rem(S.count/n,1) == 0
        CG = Inputs.CGFuelFit(Inputs.FM-S.Wfb(i)/g);
    end
    
    [~,a,~,rho] = atmosisa(S.h(i)); 
    M = S.V(i)/a;
    V = Mcr*a; % constant mach speed
        
    % Forces
    L = S.W(i)*cos(S.gamma(i));
    CL = (2*L/(rho*S.V(i)^2*Sw));
    CD = Inputs.DragModuleHandle.DragPolarClean(CL,CG);
    D = 0.5*rho*S.V(i)^2*Sw*CD;
    T = S.W(i)/g*dV_dt+D+S.W(i)*sin(S.gamma(i));
    
    %% Propeller Efficiency 
%     Airspeed    = S.V(i);
%     Thrust      = T;
%     Altitude    = S.h(i);
%     [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);
    PropEfficiency = obj.Aircraft.PerformanceParameters.CruisePropEfficiency;
    %%
    S.CLM2(i) = CL*M^2;
    S.CD(i) = CD;
    S.CL(i) = CL;
    % Derivatives
    dV_dt = (V-S.V(i))/dt; 
    dgamma_dt = 0;
    if cruiseScenario == 2 % cruise climb (scenario 2)
        rho_goal = S.W(i)/(W_init/rho_init); % Cruise altitude flexibility of jet transport aircraft, Filippone
        h_goal = interp1(rho_isa,h_isa,rho_goal);
        if h_goal > S.h(i) 
            dh_dt = (h_goal - S.h(i))/dt;
        else
            dh_dt = 0;
        end
        S.gamma(i) = asin(dh_dt/S.V(i)); % climb to the new calculated altitude       
    elseif cruiseScenario == 3 % step climb (scenario 3)
        rho_goal = S.W(i)/(W_init/rho_init);
        h_goal = interp1(rho_isa,h_isa,rho_goal); % altitude to fly at with reduced weight due to fuel burn
        dh_goal = h_goal - S.h(i); % difference between the desired altitude and current altitude
        if dh_goal > 0.5*climbInterval % if this difference is larger than half the step climb size (default 2,000 feet), initiate step climb
            stepclimbswitch = true;
        end
        if hstep > climbInterval % if the aircraft has climbed more than the step climb size, resume horizontal flight and reset step climb controls
            stepclimbswitch = false; 
            hstep = 0;
        end
        if stepclimbswitch      
            dh_dt = ft2m(RoCstep)/60; % ft/min to m/s
            hstep = hstep + dh_dt*dt; % counts the altitude climbed during this step climb 
            S.gamma(i) = asin(dh_dt/S.V(i));
        else % constant altitude=- cruise
            S.gamma(i) = 0;
            dh_dt = 0;
        end
    else % constant altitude (scenario 1)
        dh_dt = 0; 
    end
    dR_dt = S.V(i)*cos(S.gamma(i));
    EAS = S.V(i) * sqrt(rho/1.225);

    Power = T*S.V(i)/PropEfficiency;
  
    MaxTurbopropPower = PMaxProp(EAS,S.h(i))*Inputs.WTloadingResults.TotalPower;

    if Power > MaxTurbopropPower
        Power = MaxTurbopropPower;
    end
    Psetting = Power/MaxTurbopropPower;


    if Inputs.Detail == 2 % Switch between simple or altitude/Mach-based SFC
       BSFC = SFCProp(EAS,S.h(i),Psetting);
    else
        BSFC = Inputs.engineResults.CruiseBSFC;
    end
    
    if ~S.fakefuel(end)
        dWfb_dt = g*BSFC*Power/(1000*1000*3600);
        dW_dt = -dWfb_dt;
        S.fakefuel(i+1) = false;
    else
        dWfb_dt = 0;
        dW_dt = 0;
        S.fakefuel(i+1) = S.fakefuel(i) + g*BSFC*Power/(1000*1000*3600);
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
    if cruiseScenario == 3 % Allows for plotting of optimal cruise altitude in step climb scenario
        S.h_goal(i+1) = h_goal;
    end
       
    S.T(i)=T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.cruiseBSFC=BSFC;
    S.Pset(i)=Psetting;
    S.MaxTurbopropPower(i)=MaxTurbopropPower;
    S.flag = 0;
    
    % Check for normal progression of cruise
    if S.Wfb(i+1) >= Inputs.FM*g
        warning('Aircraft is out of fuel during cruise!')
%         obj.plotMission(S,Inputs);
        %keyboard
    end
    

    i = i+1;
  
end

%% Output
R.count = S.count;
R.Thrustendcruise=S.T(i-1);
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

function [R,S] = takeoff(obj,Inputs,S,VR,Vef,Abort)
% This function simulates a takeoff phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 
% VR = Rotation speed [m/s]
% Vef = Speed at which an engine fails [m/s]
% Abort = 0 for no engine abort, 1 for engine abort scenario

%% Initial conditions and settables
dt = 0.1; % iteration time step size in seconds
i = S.count(1);
abortswitch = 0;
h_screen = distdim(35,'feet','meters'); % screen height

ATM = Atmosphere(0);

% Settings
q_rot = obj.Controller.getSetting('thetarotation')*2*VR/obj.Aircraft.findPart('MainWing').meanAeroChord; % pitch rotation speed after VR in rad
theta_target = deg2rad(obj.Controller.getSetting('AoATakeOff')); % target take-off pitch angle in rad
miu_g = obj.Controller.getSetting('groundfrictioncoefficient'); % ground friction coefficient
dCD_engineinoperative = obj.Controller.getSetting('dCDengineinoperative');% Engine inoperative drag increase
dCD_asym = obj.Controller.getSetting('dCDasymmetric'); % Asymmetric
dCD_lg = obj.Controller.getSetting('dCDlandinggear');  % Landing gear drag increase
R_TO = obj.Aircraft.Requirements.TakeOffDistance;

%% Load parameters
% MaxContPowerSetting = obj.Controller.getSetting('MaxContPowerSetting');
% if Inputs.WTloadingResults.TW*Inputs.TOM*ATM.Gravity>Inputs.WTloadingResults.TotalStaticThrust
%     Ttakeoff = Inputs.WTloadingResults.TW*Inputs.TOM*ATM.Gravity/MaxContPowerSetting;
% else
%     Ttakeoff = Inputs.WTloadingResults.TotalStaticThrust/MaxContPowerSetting; % Maximum take-off thrust, adjusted from maximum continuous thrust
% end
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    Engines = obj.Aircraft.findPart('Engine');
    %dirty fix for hybrid method running conventional aircraft only.
    Ttakeoff = Engines{1}.Thrust*length(Engines);
else
    Ttakeoff = Inputs.WTloadingResults.TotalStaticThrust;
end

Sw = obj.Aircraft.Reference.Area; 
b = obj.Aircraft.Parts.MainWing.Span;

% Create take-off configuration CL-alpha curve
% CLs = Inputs.HLD.to_lift_curve.curve.CL;
% alphas = Inputs.HLD.to_lift_curve.curve.alpha;
% CLcurveTO = polyfit(alphas,CLs,3)
CLcurveTO =  [  -0.0001    0.0007    0.1064    0.8016]; % Needs to be updated when HLD works
% Create take-off configuration drag polar
AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;


%% Mission iterations
while S.h(i) < h_screen % climb until screen height is reached
   
    M = S.V(i)/ATM.SpeedOfSound;
    
    % Forces
    wing = obj.Aircraft.findPart('MainWing');
    if isa(wing,'BoxWing')
        incidence = wing.FrontWing.Twists(1);
    else
        incidence = wing.Twists(1);
    end
    alpha = S.theta(i)-S.gamma(i)+deg2rad(incidence); % AoA = Pitch - Flight path + wing incidence
    CL = polyval(CLcurveTO,alpha*180/pi);
    CD = Inputs.DragModuleHandle.DragPolarTakeoff(CL);
    CL = CL*(1+0.2*exp(-4.9*S.h(i)/b));   % Ground effect. From R.J. Schoustra
    L = 0.5*ATM.Density*S.V(i)^2*Sw*CL;    
    if S.h(i)/b <= 0.1
        CD = CD*(0.48+0.35*S.h(i)/b);    % Ground effect for H/b <= 0.1. From R.J. Schoustra
    else
        CD = CD*(1-(0.84)/(0.064+exp(5.1*S.h(i)/b)));    % Ground effect for H/b > 0.1. From R.J. Schoustra
    end
	% Drag increase due to landing gear is already in drag polar!

    D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
    T = Ttakeoff;     
    
    % Engine failure
    if Abort ~= 0 && S.V(i) > Vef 
        abortswitch = 1;
    end
    
    % Continued take-off scenario with OEI
    noEngines = length(obj.Aircraft.findPart('Engine'));
    if Abort == 1 && abortswitch == 1 
        T = ((noEngines-1)/noEngines) * Ttakeoff; % One engine inoperative
        D = D+(dCD_asym+dCD_engineinoperative)*0.5*ATM.Density*S.V(i)^2*Sw; % Increase in drag due to OEI
    end
    
    % Ground friction drag
    if S.h(i) == 0 && S.W(i) > L
        Ng = S.W(i)-L;
        Dg = miu_g*Ng;
    else
        Ng = 0;
        Dg = 0;
    end
    
    % Derivatives
    if S.V(i) <= VR && S.h(i) == 0
        dgamma_dt = 0;
    else
        dgamma_dt = ATM.Gravity/(S.W(i)*S.V(i))*(L-S.W(i)*cos(S.gamma(i))+Ng*cos(S.gamma(i)));        
    end
    
    if S.V(i) > VR && S.theta(i) < theta_target % Pitch up after VR up to the target pitch angle
        dtheta_dt = q_rot; 
    else
        dtheta_dt = 0; 
    end
    
    dV_dt = ATM.Gravity/S.W(i)*(T-D-S.W(i)*sin(S.gamma(i))-Dg);
    dh_dt = S.V(i)*sin(S.gamma(i));
    dR_dt = S.V(i)*cos(S.gamma(i));
    if Inputs.Detail == 2 % Switch between simple or altitude/Mach-based SFC
        TSFC = feval(Inputs.SFCf.climb,S.h(i)/1000,M)/(3600*ATM.Gravity); % lb/lbfh to kg/Ns
    else
        TSFC = Inputs.engineResults.CruiseSFC/(3600*ATM.Gravity); % lb/lbfh to kg/Ns 
    end
    dWfb_dt = TSFC*T*ATM.Gravity;
    dW_dt = -dWfb_dt; 
    [dCO2eqCO2_dt,dCO2eqH2O_dt,dCO2eqNOx_dt] = obj.emissions(dWfb_dt/ATM.Gravity,S.h(i));
    
    % Calculate iteration step
    S.t(i+1) = S.t(i)+dt;
    S.h(i+1) = S.h(i)+dh_dt*dt;
    S.R(i+1) = S.R(i)+dR_dt*dt;
    S.V(i+1) = S.V(i)+dV_dt*dt;
    S.W(i+1) = S.W(i)+dW_dt*dt;
    S.Wfb(i+1) = S.Wfb(i)+dWfb_dt*dt;
    S.gamma(i+1) = S.gamma(i)+dgamma_dt*dt;
    S.theta(i+1) = S.theta(i)+dtheta_dt*dt;
    S.fakefuel(i+1) = false;
    if S.theta(i+1) > theta_target
        S.theta(i+1) = theta_target;
    end
    
    S.T(i+1) = T;
    S.Tavail1(i+1) = T;
    S.Tavail2(i+1) = T;
  
    S.CO2eqCO2(i+1) = S.CO2eqCO2(i)+dCO2eqCO2_dt*dt; 
    S.CO2eqH2O(i+1) = S.CO2eqH2O(i)+dCO2eqH2O_dt*dt; 
    S.CO2eqNOx(i+1) = S.CO2eqNOx(i)+dCO2eqNOx_dt*dt; 
    
    CLmaxTO = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;
    V_stall = sqrt(2*S.W(i+1)/(ATM.Density*Sw*CLmaxTO));
    
    if S.h(end) > 0 && S.V(end) < V_stall
        warning('Aircraft stalled on OEI takeoff, try to reduce theta takeoff')
 %       keyboard
    end
    if S.R(end)>R_TO && (S.W(end)>L || S.h(end)==S.h(1))
        warning('Aircraft reached end of runway before takeoff.')
%        keyboard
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
R.theta = S.theta(i);
R.CO2eqCO2 = S.CO2eqCO2(i);
R.CO2eqH2O = S.CO2eqH2O(i);
R.CO2eqNOx = S.CO2eqNOx(i);

R.T = S.T(i);
end

function [R,S] = takeoffprop(obj,Inputs,S,VR,Vef,Abort)
% This function simulates a takeoff phase

% % Inputs
% Inputs = Includes loaded data of other modules
% S = Initial state of the aircraft at the start of the phase 
% VR = Rotation speed [m/s]
% Vef = Speed at which an engine fails [m/s]
% Abort = 0 for no engine abort, 1 for engine abort scenario

%% Initial conditions and settables
dt = 0.1; % iteration time step size in seconds
ATM = Atmosphere(0);
g = ATM.Gravity;
rho = ATM.Density;
% a = ATM.SpeedOfSound;
i = S.count(1);
abortswitch = 0;
h_screen = distdim(35,'feet','meters'); % screen height
%%%h_lo = 0.05;

% Settings
q_rot = obj.Controller.getSetting('thetarotation')*2*VR/obj.Aircraft.findPart('MainWing').meanAeroChord; % pitch rotation speed after VR in rad
theta_target = obj.Controller.getSetting('thetatarget'); % target take-off pitch angle in rad
miu_g = obj.Controller.getSetting('groundfrictioncoefficient'); % ground friction coefficient
dCD_engineinoperative = obj.Controller.getSetting('dCDengineinoperative');% Engine inoperative drag increase
dCD_asym = obj.Controller.getSetting('dCDasymmetric'); % Asymmetric
% dCD_lg = obj.Controller.getSetting('dCDlandinggear'); % Landing gear drag increase
R_TO = obj.Aircraft.Requirements.TakeOffDistance;

noEngines = length(obj.Aircraft.findPart('Engine'));

%% Engine Parameters
Engine      = obj.Aircraft.Parts.Engine1;
PropDiameter= Engine.Fan.Diameter;

%% Load parameters
%assumes take off is max power
Ptakeoff = Inputs.WTloadingResults.TotalPower;
  
Tstatic = Ptakeoff^(2/3)*(4*rho*pi*(PropDiameter/2)^2)^(1/3)*0.9; % This is .9 actuator disk
% warning('fix this')


Sw = obj.Aircraft.Reference.Area; 
b = obj.Aircraft.Parts.MainWing.Span;


% Create take-off configuration CL-alpha curve
% CLs = Inputs.HLD.to_lift_curve.curve.CL;
% alphas = Inputs.HLD.to_lift_curve.curve.alpha;
% CLcurveTO = polyfit(alphas,CLs,3)
CLcurveTO =  [  -0.0001    0.0007    0.1064    0.8016]; % Needs to be updated when HLD works
% Create take-off configuration drag polar
% AR = obj.Aircraft.ConfigurationParameters.WingAspectRatio;
% CD0TakeOff = Inputs.performanceResults.CD0TakeOff;
% eTakeOff = Inputs.performanceResults.OswaldTakeOff;
% kTakeOff = 1/(pi*AR*eTakeOff);
Psetting = 1; %power setting is actually more than one, but BSFC cant be known for that

% [~,a,~,rho] = atmosisa(0); % constant altitude, density only needs to be calculated once    

%% Mission iterations
T = Tstatic; 
while S.h(i) < h_screen % climb until screen height is reached  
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
    %CD = CD ;% already includes drag penalty in drag polar! + dCD_lg; % Drag increase due to landing gear
    D = 0.5*ATM.Density*S.V(i)^2*Sw*CD;
    
    %To deal with static case
    if S.V(i)<1
        speed = 1;
    else
        speed = S.V(i);
    end
    
    %% Propeller Efficiency 
%     Airspeed    = S.V(i);
%     Thrust      = T;
%     Altitude    = S.h(i);
%     [PropEfficiency] = PropellerModel.getPropEfficiency(obj, Airspeed, Thrust, Altitude);
    PropEfficiency = obj.Aircraft.PerformanceParameters.TakeOffPropEfficiency;
   
%%

     % Engine failure
    if Abort ~= 0 && S.V(i) > Vef 
        abortswitch = 1;
    end
    
    % Continued take-off scenario with OEI
    if Abort == 1 && abortswitch == 1 
        T = ((noEngines-1)/noEngines) * Tstatic; % One engine inoperative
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
            BSFC = SFCProp(S.V(i),S.h(i),Psetting);%beun by nick?*1.05;
    else
            BSFC = Inputs.engineResults.CruiseBSFC; %gram/kWh
    end

    dWfb_dt = g*BSFC*Ptakeoff/(1000*1000*3600);
    dW_dt = -dWfb_dt;
    [dCO2eqCO2_dt,dCO2eqH2O_dt,dCO2eqNOx_dt] = obj.emissions(dWfb_dt/g,S.h(i));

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
    
    S.T(i)=    T;
    S.Drag(i)=D;
    S.eff(i)=PropEfficiency;
    S.BSFC(i)=BSFC;
    S.Pset(i)=Psetting;
   


    
    i = i+1;
    S.count = S.count+1;
    
    
    if S.h(end) > 0 && S.V(end) < V_stall
        warning('Aircraft stalled on OEI takeoff, try reduce theta takeoff')
   %     keyboard
    end
    if S.R(end)>R_TO && (S.W(end)>L || S.h(end)==S.h(1))
        warning('Aircraft reached end of runway before takeoff.')
    %    keyboard
    end
    
 %new thrust
    T=(Ptakeoff*PropEfficiency)/speed;
end

%% Output
R.Thrustendtakeoff=T;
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

end

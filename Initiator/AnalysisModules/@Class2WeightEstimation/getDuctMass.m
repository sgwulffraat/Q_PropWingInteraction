function [Mass] = getDuctMass(obj, PropMass)
%% Function Description
% This function estimates the mass of the nacelle. For unducted propellers
% this is the nacelle around the gasturbine. For ducted propellers, this is
% the duct itself. 

% This is the mass of ONE duct

% -- References -- 
% P. Lolis. Development of a Preliminary Weight Estimation Method for Advanced Turbofan Engines. PhD thesis,
% Cranfield University School of Engineering, July 2014

% Nick van den Dungen (2016)
        

%%NB this file is not used!

%% Inputs

% Get MTOM
MTOM = obj.WeightResults.HarmonicMission.MTOM;

CorrectionFactor = 1.50; 
tmin        = 1.5e-3;                                 % Minimum skin thickness for the duct               [m]

Engine      = obj.Aircraft.Parts.Engine1;           % Get 1st Engine object
Fan         = Engine.Fan;                           % Get Fan object of the 1st engine
Nacelle     = Engine.Nacelle;                       % Get Nacelle/Duct object of the 1st engine
Centerbody  = Engine.Centerbody;                    % Get Centerbody object of the 1st engine
        
chord       = Engine.Nacelle.Length;                % Duct chord length                                 [m]
RevProperties = getRevProperties(Nacelle);  
ArcLength   = RevProperties.ArcLength;              % Arclength of the entire airfoil of the nacelle    [m]
rR          = Fan.RadialPositions;                  % Radial positions of the fan/propeller             [-]
cR          = Fan.ChordDistribution;                % Chord distribution along the fan radius           [-]
Rprop       = Fan.Diameter/2;                       % Fan radius                                        [m]      
Rhub        = Centerbody.Radius;                    % Centerbody radius                                 [m]
Nblades     = Fan.NoBlades;                         % Number of blades                                  [-]
      
% Correction Factor for Nacelle Mass
NacelleWeightFactor = obj.Controller.getSetting('NacelleWeightFactor'); 

%% Define Take-Off Analysis Conditions
Altitude = 0;                                                           % Altitude                          [m]
CLmax   = obj.Controller.Aircraft.PerformanceParameters.CLmaxTakeOff;   % Maximum lift coefficient          [-]
ATM     = Atmosphere(Altitude);                                         % Atmospheric conditions            [-]
Area    = obj.Aircraft.Parts.MainWing.Area;                             % Wing surface area                 [m^2]  

% Compute Stall Speed [m/s]
Airspeed= sqrt(MTOM*ATM.Gravity/(CLmax*0.5*ATM.Density*Area));

% Determine Advance Ratio, J [-]
RPM     = obj.Controller.getSetting('RPM');                             % Propeller rpm                     [1/min]
Omega   = rpm2rads(RPM);                                                % Propeller rotational velocity     [rad/s]
AdvanceRatio = PropellerModel.getAdvanceRatio(Fan.Diameter, RPM, Airspeed);

% Define Blade Pitch [deg]
Fan.BladePitch = 45;
%% Perform Take-Off analysis with DFDC

% Store Inputs in DFDC struct
Input.Altitude      = Altitude;
Input.Airspeed      = Airspeed;
Input.AdvanceRatio  = AdvanceRatio;
obj.Controller.AnalysisModules.DFDC.Input = Input;

% Run DFDC
obj.Controller.runModule('DFDC') 
DfdcResults = obj.Controller.getModuleResults('DFDC');

%% Determine Duct Material Thicknesses
% Density based method from Cranfield University

% Radius over which a rotation will be made [m]
Radius = Rprop+Engine.FanTipClearance;
                       
% Determine maximum pressure inside duct
Cp = DfdcResults.Pressures.Duct.Cp;                     % Pressure distribution inside the duct [-]
q  = DfdcResults.Pressures.Duct.q;                      % Dynamic pressures                 [-]
Cpmin = min(Cp);                                        % Minimum Cp value                  [-]
i = find(Cp == Cpmin);                                  % Find row in Cp vector
Qi = q(i);                                              % 0.5*rho*V^2 at minimum Cp         [Pa]
Pdyn    = abs(Cpmin*q(i)*chord);                        % Dynamic pressure at mimimum Cp    [Pa]
Pstat   = ATM.Pressure;                                 % Static pressure                   [Pa]
Ptot    = Pstat+Pdyn;                                   % Maximum total pressure            [Pa]
        
% --- Skin thickness for hoop stress (pressure vessel theory) ---
MaterialID = 'al7075t6';
% Since the duct will generate a large negative pressure
% distribution on the lower side of the airfoil, it will generate a
% negative lift. Hence the duct is pushed towards the centerbody.
% Therefore the maximum stress should be based on the compressive
% yield strength
rho1        = Material(MaterialID).Density; % Density   [kg/m^3]
SigmaMax    = Material(MaterialID).CompressiveYieldStrength;  % [Pa]
% Determine required miminum material thickness
tpres = Ptot*Radius*2/(2*SigmaMax); % Required mimimum skin thickness [m]              
% Check for minimum wall thickness
if tpres<tmin
    tpres = tmin;
end

% Mass of outer shell
Volume1 = tpres*ArcLength*2*pi*Radius;  %[m^3]
Mass1   = Volume1*rho1;                 % [kg]

% --- Skin thickness for blade containment ---
MaterialID      = 'kevlar49';
rho2            = Material(MaterialID).Density;           % Density   [kg/m^3]
YoungsModulus   = Material(MaterialID).YoungModulus;     % Density   [kg/m^3]
SigmaMax = Material(MaterialID).TensileYieldStrength;     % [Pa]
% Determine radial location of the propeller centroid
rR_n = sum(rR.*cR)/sum(cR);
% Determine c/R at r/R_n
cR_n = interp1(rR, cR, rR_n);
% Blade chord [m]
Cblade = cR_n*Rprop;           
% Blade height [m]
Hblade = Rprop-Rhub;
% Determine kinetic energy of a propeller blade [J]
Ekin = 0.5*(PropMass/Nblades)*(Omega*rR_n*Rprop)^2;
% Determine required miminum material thickness
tcon = (0.4*Ekin*YoungsModulus)/(SigmaMax^2*Hblade*Cblade);
% Check for minimum wall thickness
if tcon<tmin
    tcon = tmin;
end
% Mass of outer shell
WidthFactor = 1.2;                  % [-]       Factor which determines the maximum width of the kevlar shell, based on the max prop blade chord
Width = max(cR)*Rprop*WidthFactor;  % [m]
Volume2 = tcon*Width*2*pi*Radius;   % [m^3]
Mass2   = Volume2*rho2;             % [kg]

Mass = (Mass1+Mass2)*CorrectionFactor*NacelleWeightFactor;

end % End of function


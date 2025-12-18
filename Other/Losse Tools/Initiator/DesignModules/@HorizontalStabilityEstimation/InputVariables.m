 function [AircraftData, Aero] = InputVariables(obj)
%--------------------------------------------------------------------------
% In this MATLAB script assumptions are made, which are required in the
% longitudinal stability and control analysis. Also input dependent
% parameters are calculated within this script. 
%
% Written by: Quinten Jansen (2014)
% Modified and corrected by: Malcom Brown (2016)
% Updated by: Nick van den Dungen (2016)
% Update 2018
%--------------------------------------------------------------------------

Wing = obj.Aircraft.findPart('MainWing');
WingArea = Wing.Area;

Class2WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
AircraftData.WeightResults = Class2WeightResults;

% Determine the LEMAC and the MAC of the wing
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

StaticMarginSetting = obj.Controller.getSetting('StaticMargin');
% Static stability margin is adjustable from the input.XML (optional) 
if isnan(StaticMarginSetting) % initial check for old xml without setting present
    Aero.SM = 0.05;           % default (no input) value of 0.05            % [-] Static stability margin
else
    Aero.SM = StaticMarginSetting;
end
%disp(['SM = ' num2str(Aero.SM)]);
AircraftData.DataPoints = 10000;                                                % [-] Number of data points
AircraftData.WingReferenceArea = obj.Aircraft.Reference.Area;               % [m^2] Wing reference surface area
AircraftData.MAC = MAC;                                                     % [m] Mean Aerodynamic Chord

AircraftData.AreaRatio = linspace(0,1,AircraftData.DataPoints);             % [-] Tail to wing area ratio
Engines = obj.Aircraft.findPart('Engine',true);
nonElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Turbine')),Engines));
HTailPart = obj.Aircraft.findPart('HorizontalTail');
VTailParts = obj.Aircraft.findPart('VerticalTail',true);
if ~strcmpi(nonElectEngines{1}.Type,'DuctedFan') && ~isempty(HTailPart) && ~isempty(VTailParts)
    AircraftData.TailArea = HTailPart.Area;   % [m^2] Current tail surface area
    AircraftData.AreaRatioDes = AircraftData.TailArea/AircraftData.WingReferenceArea;% [-]   Current tail to wing reference area ratio
end
AircraftData.RandomString = randstr(10);                                    % [-] Random string used for file names
AircraftData.WingShift = 0.05;                                              % [-] Shift in the wing position as a fraction of the fuselage length
AircraftData.FuselageLength = obj.Aircraft.Parts.Fuselage.Length;           % [m] Fuselage length

Aero.FlapDeflection.Cruise  = obj.Controller.getSetting('flapAngleCruise');                                           % [deg] Geometric flap deflection during cruise
Aero.FlapDeflection.Takeoff = obj.Controller.getSetting('flapAngleTakeOff');                                          % [deg] Geometric flap deflection during take-off
Aero.FlapDeflection.Landing = obj.Controller.getSetting('flapAngleLanding');                                          % [deg] Geometric flap deflection during landing
Aero.SlatDeflection.Cruise  = obj.Controller.getSetting('slatAngleCruise');                                           % [deg] Geometric slat deflection during cruise
Aero.SlatDeflection.Takeoff = obj.Controller.getSetting('slatAngleTakeOff');                                          % [deg] Geometric slat deflection during take-off
Aero.SlatDeflection.Landing = obj.Controller.getSetting('slatAngleLanding');                                          % [deg] Geometric flap deflection during landing

AircraftData.FlareAltitude = 2;                                             % [m] Landing altitude


SeaLevelAtmosphere = Atmosphere(0);                                        % [-] Obtain sea level atmosphere
CruiseAtmosphere = Atmosphere(obj.Aircraft.Requirements.Altitude);                             % [-] Obtain cruise level atmosphere

Aero.Gravity = SeaLevelAtmosphere.Gravity;                                 % [m/s^2] Gravity acceleration
Aero.Density.SeaLevel = SeaLevelAtmosphere.Density;                        % [kg/m^3] Air density at sea level
Aero.SpeedOfSound.SeaLevel = SeaLevelAtmosphere.SpeedOfSound;              % [m/s] Speed of sound at sea level
Aero.SpeedOfSound.Cruise = CruiseAtmosphere.SpeedOfSound;                  % [m/s] Speed of sound at cruise altitude
Aero.Density.Cruise = CruiseAtmosphere.Density;                            % [k/m^3] Air density at cruise altitude
Aero.Mach.Cruise = obj.Aircraft.Requirements.CruiseMach;                   % [-] Cruise Mach number
Aero.CLmax.Clean = obj.Aircraft.PerformanceParameters.CLmaxClean;             % [-] CLmax in clean condition
% Aero.CLmax.Cruise = Aero.CLmax.Clean;                                            % [-] CLmax in cruise condition
cruiseCL = (Class2WeightResults.HarmonicMission.MTOM * CruiseAtmosphere.Gravity) / ...
    (0.5*CruiseAtmosphere.Density*(obj.Aircraft.Requirements.CruiseMach*CruiseAtmosphere.SpeedOfSound)^2*obj.Aircraft.Reference.Area);
Aero.CL.Cruise = cruiseCL;                                                            % CL in cruise condition -> you don't cruise at CLmax
Aero.CLmax.Landing = obj.Aircraft.PerformanceParameters.CLmaxLanding;         % [-] CLmax in landing flap condition
Aero.CLmax.Takeoff = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;         % [-] CLmax in takeoff flap condition

if isfield(obj.Aircraft.Requirements, 'ApproachSpeed') && isfield(obj.Aircraft.Requirements, 'LandingDistance')
    Vapproach1 = obj.Aircraft.Requirements.ApproachSpeed;
    LandingDistance_feet = m2ft(obj.Aircraft.Requirements.LandingDistance);
    Vapproach2 = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
    %critical
    Vapproach = min([Vapproach1, Vapproach2]);
elseif isfield(obj.Aircraft.Requirements, 'ApproachSpeed')
    Vapproach = obj.Aircraft.Requirements.ApproachSpeed;
elseif isfield(obj.Aircraft.Requirements, 'LandingDistance')
    % Methods used in this function are from Roskam (p1, Ch.3)
    LandingDistance_feet = m2ft(obj.Aircraft.Requirements.LandingDistance);
    Vapproach = kts2ms(sqrt(LandingDistance_feet / 0.3));         % Approach speed in landing configuration [m/s]  
else
    error('No approach speed or landing distance requirement');
end

% used 1.23 as opposed to the usual 1.3 (Roskam part 1) on request of R. Vos since design id for 1g stall conditions
Aero.Velocity.VS.Landing = Vapproach / 1.23;
Aero.Velocity.VS.Takeoff = sqrt((Class2WeightResults.HarmonicMission.MTOM*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(Aero.CLmax.Takeoff)));     % [m/s] Stall take-off velocity
Aero.Velocity.VR.Takeoff = Aero.Velocity.VS.Takeoff*1.05;                   % [m/s] Rotation take-off velocity
Aero.Velocity.VR.Landing = Aero.Velocity.VS.Landing*1.05;                   % [m/s] Rotation landing velocity
Aero.Mach.Landing = Aero.Velocity.VS.Landing/SeaLevelAtmosphere.SpeedOfSound;
Aero.Mach.Takeoff = Aero.Velocity.VS.Takeoff/SeaLevelAtmosphere.SpeedOfSound;

AircraftData.CGMin = Class2WeightResults.CGfly(1,:);                       % [-] Aft cg position
AircraftData.CGMax = Class2WeightResults.CGfly(2,:);                       % [-] Forward cg position

AircraftData.NumberOfEngines = length(Engines);
%check this!!!
AircraftData.FlareAltitude = 2;                                             % [m] Landing altitude
AircraftData.PitchRate.Takeoff = obj.Controller.getSetting('thetarotation')*2*Aero.Velocity.VR.Takeoff/MAC;                                            % [rad/s] Pitch rate during take-off
AircraftData.PitchRate.Landing = obj.Controller.getSetting('thetarotation')*2*Aero.Velocity.VR.Landing/MAC;                                            % [rad/s] Pitch rate during take-off

% Determine the values for KN, LN and ZT: Torenbeek Appendix E
for i = 1%:AircraftData.NumberOfEngines
    
    % KN = correction factor for Nacelle location [-]
    switch Engines{i}.Location
        case obj.Aircraft.Parts.MainWing.Name
            AircraftData.KN(i) = -4.0;
        case obj.Aircraft.Parts.Fuselage.Name
            AircraftData.KN(i) = -2.5;
        case obj.Aircraft.Parts.HorizontalStabiliser.Name
            AircraftData.KN(i) = -2.5;
            warning('KN factor not checked for Htail-mounted engines')
        case obj.Aircraft.Parts.VerticalStabiliser.Name
            AircraftData.KN(i) = -1.5;         % this is assumed since the nacelle contribution will be lessened compared to fuselage mounted since it is blanketed by the fuselage (tri-engine) 
        otherwise
            AircraftData.KN(i) = -2.5;
    end
    
    % LN = distance between Wing AC and LE of wing mounted engines, or TE
    % of fuselage mounted engines. [m]
    if LEMAC + 0.25*MAC >= Engines{i}.Position(1)
        AircraftData.LN(i) = LEMAC + 0.25*MAC - Engines{i}.Position(1);
    else
        AircraftData.LN(i) = ((LEMAC + 0.25*MAC)-(Engines{i}.Position(1)+Engines{i}.Length));
    end
    
    % ZT = distance between the cg and thrust line [m]; positive if cg
    % above thrust line
    AircraftData.ZT(i) = AircraftData.CGMax(3) - Engines{i}.Position(3); %assumed z position of cg same for all cases


    AircraftData.EngineDiameter(i) = nonElectEngines{i}.Diameter;
    AircraftData.EngineType(i) = string(nonElectEngines{i}.Type);
    AircraftData.EngineLocation(i) = string(nonElectEngines{i}.Location);

    if strcmp(nonElectEngines{i}.Type, 'TurboProp') || strcmp(nonElectEngines{i}.Type, 'ElectroProp') || strcmp(nonElectEngines{i}.Type, 'TurboGen')
        AircraftData.NacelleDiameter(i) = nonElectEngines{i}.Centerbody.Diameter;
    else
        AircraftData.NacelleDiameter(i) = nonElectEngines{i}.Nacelle.Diameter;
    end
    
    if strcmp(nonElectEngines{i}.Type, 'TurboProp') || strcmp(nonElectEngines{i}.Type, 'DuctedFan')
        % In case of propeller aircraft, convert propeller power to propeller thrust
        % NOTE that the take-off is the critical condition
        Airspeed = Aero.Velocity.VR.Takeoff;                                           % t/o velocity           [m/s]
        PropEfficiency = obj.Aircraft.PerformanceParameters.TakeOffPropEfficiency;              % Get takeoff efficiency    [-]
        AircraftData.EngineThrustTO(i) = nonElectEngines{i}.Power * PropEfficiency / Airspeed;        % Engine thrust             [N]
    elseif strcmp(nonElectEngines{i}.Type, 'TurboGen')
        AircraftData.EngineThrustTO(i) = 0;
%     elseif isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration') 
%         Airspeed = Aero.Velocity.VR.Takeoff;                                           % t/o velocity           [m/s]
%         WTres = obj.Controller.getModuleResults('WingThrustLoading');
%         MTOM = Class2WeightResults.HarmonicMission.MTOM;
%         PropEfficiency = obj.Aircraft.PerformanceParameters.Eta.P_EM.TO;
%         AircraftData.EngineThrustTO = (1/(WTres.ComponentWP.EM/MTOM))*PropEfficiency/Airspeed;
%     elseif strcmp(Engines{i}.Type, 'ElectroProp')
%         Airspeed = Aero.Velocity.VR.Takeoff;                                           % t/o velocity           [m/s]
%         WTres = obj.Controller.getModuleResults('WingThrustLoading');
%         MTOM = Class2WeightResults.HarmonicMission.MTOM;
%         PropEfficiency = obj.Aircraft.PerformanceParameters.Eta.P_EM.TO;
%         AircraftData.EngineThrustTO = (1/(WTres.ComponentWP.EM/MTOM))*PropEfficiency/Airspeed;
    else
        AircraftData.EngineThrustTO(i) = nonElectEngines{i}.Thrust;
    end
    
    % Define number of blades
    AircraftData.NumberOfBlades(i) = nonElectEngines{i}.Fan.NoBlades;
    AircraftData.FanDiameter(i)    = nonElectEngines{i}.Fan.Diameter;
    AircraftData.FanX(i)           = nonElectEngines{i}.Fan.Position(1);
end

%Cannot find this in Torenbeek, removed.
% % Determine the contribution of the nacelle on the pitching moment
% if AircraftData.CGMax(3) -  Engines{1}.Position(3) >= 0
%     Aero.CMac.Nacelle = -0.05;
% elseif AircraftData.CGMax(3) -  Engines{1}.Position(3) < 0
%     Aero.CMac.Nacelle = 0.02;
% end
if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
        % If hybridisation of systems is enabled the electrical system is mostly taken by the hybrid system
        % there is no need for an APU and the flight controls are electrified giving ~20% mass reduction
        % !!! This is all assumed - M. Brown
    WingThrustResults = obj.Controller.getModuleResults('Class1Hybrid');
    Aero.PowerWeight = WingThrustResults.WP;
    Aero.ThrustWeight = 1/Aero.PowerWeight * PropEfficiency/Airspeed; % NOTE that this is for t/o        
else   
    if strcmp(nonElectEngines{1}.Type, 'TurboProp') || strcmp(nonElectEngines{1}.Type, 'DuctedFan') || strcmp(nonElectEngines{1}.Type, 'ElectroProp') 
        WingThrustResults = obj.Controller.getModuleResults('WingThrustLoading');
        Aero.PowerWeight = WingThrustResults.WP;
        Aero.ThrustWeight = 1/Aero.PowerWeight * PropEfficiency/Airspeed; % NOTE that this is for t/o
    else
        WingThrustResults = obj.Controller.getModuleResults('WingThrustLoading');
        Aero.ThrustWeight = WingThrustResults.TW;
    end
end

% Determine the max lift coefficient of the tail dependent on the type of controll of the tail
% Third year aerospace systems controllability slides
switch lower(obj.Controller.getSetting('TailControl'))
    case 'adjustable'
        Aero.CLh.Landing    = -0.8;         
        Aero.CLh.Cruise     = -0.8;         
        Aero.CLh.Takeoff    = -0.8;         
    case 'full moving'
        Aero.CLh.Landing    = -1.0;
        Aero.CLh.Cruise     = -1.0;         
        Aero.CLh.Takeoff    = -1.0;                
    case 'fixed'
        Aero.CLh.Landing    = -0.35*obj.Controller.getSetting('HorizontalTailAspectRatio')^(1/3);
        Aero.CLh.Cruise     = -0.35*obj.Controller.getSetting('HorizontalTailAspectRatio')^(1/3);
        Aero.CLh.Takeoff    = -0.35*obj.Controller.getSetting('HorizontalTailAspectRatio')^(1/3);
    case 'jetvanes' 
        % Determine horizontal projected surface areas of nacelle +
        % pylon
        HTeffData   = GeometryEstimation.getHTailEffectiveness(obj, 'Design', []);
        Aero.CLh.MaxThrust  = HTeffData.CLh.MaxThrust;
        Aero.CLh.Idle       = HTeffData.CLh.Idle;
        Aero.ThrustVectoringDeltaCL = HTeffData.ThrustVectoringDeltaCL;
        Aero.CLh.Landing    = Aero.CLh.Idle; % Prop-off config
        Aero.CLh.Cruise     = Aero.CLh.Idle; % Prop-off config
        Aero.CLh.Takeoff    = Aero.CLh.MaxThrust;
        Aero.CLh.TakeoffOEI = 0.5*(Aero.CLh.MaxThrust+Aero.CLh.Idle); % Assume that one DFS is off        
    otherwise
        error('Unknown tail control method, CLh can not be determined')
end


% Determine the airspeed ratio based on tail type
switch lower(obj.Aircraft.ConfigurationParameters.TailType)
    case 'standard'
        Aero.VhV = 0.85;        % Fuselage mounted tail
    case 'ttail'
        Aero.VhV = 1;
    case 'cruciform'
        Aero.VhV = 0.95;
    case 'ductedfan'
        Aero.VhV = 0.95; %on pylon -> 0.95
end

% Define the number of stabilizing surfaces
if strcmpi(obj.Aircraft.Type,'Conventional') || strcmpi(obj.Aircraft.Type,'Canard') ||...
        strcmpi(obj.Aircraft.Type,'Bizjet')
    AircraftData.nSurfaces = 1;
elseif strcmpi(obj.Aircraft.Type,'ThreeSurface')
    AircraftData.nSurfaces = 2;
elseif strcmpi(obj.Aircraft.Type,'DUUC')
    AircraftData.nSurfaces = 1;    
end

%% DUUC Properties
if strcmpi(nonElectEngines{1}.Type,'DuctedFan') && isempty(HTailPart) && isempty(VTailParts)
    % Get HorizontalTailEffectiveness data
    Duct            = nonElectEngines{1}.Nacelle;                                   % [-]       Duct object
    RevProperties   = getRevProperties(Duct);                               % [-]       Revolution properties
    Sh = RevProperties.Sproj * length(nonElectEngines);                             % [m^2] Horizontal projected surface area of all ducts 
    AircraftData.TailArea = Sh;                                             % [m^2] Horizontal projected surface area of the "tail"
    AircraftData.AreaRatioDes = Sh/AircraftData.WingArea;
    % Design Parameter
    AircraftData.HTeffRef = obj.Controller.getSetting('HTailEffectiveness');
    AircraftData.HTailEffectiveness = 0.5:0.1:5;                            % [-]   Horizontal tail effectiveness = TailVolume*CLa_ringwing      
end

 end
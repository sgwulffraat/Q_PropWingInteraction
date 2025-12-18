function [Aircraft,Aero,Dir] = DependentVariables(obj,Aircraft)
%--------------------------------------------------------------------------
% In this MATLAB script assumptions are made, which are required in the
% longitudinal stability and control analysis. Also input dependent
% parameters are calculated within this script. 
%
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Define directories and clean the AVL folder and obtain required aircraft 
% components

% Define the directories
slash = filesep;
HomeDirectory = pwd;
Dir = struct;
Dir.HomeDir = sprintf('%s%s',HomeDirectory,slash);
Dir.AirfoilDir = sprintf('%s%sData%sAirfoilDB%s',HomeDirectory,slash,slash,slash);
Dir.AVLDir = sprintf('%s%sExternal%sAVL%s',HomeDirectory,slash,slash,slash);
Dir.PlotsDir = [Dir.HomeDir '.plots' slash 'PPStability' slash];

% Delete previous files in the folders
delete([Dir.AVLDir '*.avl'])
delete([Dir.AVLDir '*.dat'])
delete([Dir.AVLDir '*.key'])
delete([Dir.AVLDir '*.txt'])

% Obtain required aircraft components
Fuselage = obj.Aircraft.findPart('Fuselage');
Wing = obj.Aircraft.findPart('MainWing');
WingArea = Wing.surfaceArea/2;

% Obtain Class2WeightEstimation results
Class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');

% Determine the LEMAC and the MAC of the wing
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

%% Define the stability margin of the aircraft. This is the most important 
% parameter for this thesis assignment. This thesis assignment focusses on
% the influence of a decreased stability margin on the aircraft performance
% in terms of maximum take-off mass for an equal payload. By reducing the
% stability margin and running the design convergence in the Initiator, it
% is expected that the mass of major aircraft components, such as fuselage,
% engines, wing and horionztal stabilzier are reduced.

Aero.SM = 0.05;                                                            % [-] Static stability margin

%% Define global aircraft parameters

Aircraft.DataPoints = 99;                                                  % [-] Number of data points
Aircraft.AreaRatio = flip((0:1/Aircraft.DataPoints:1)');                   % [-] Tail to wing area ratio
Aircraft.RandomString = randstr(10);                                       % [-] Random string
Aircraft.AOA = [2 6];                                                      % [deg] Angles of attack, used for high-speed downwash gradient calculation
Aircraft.WingShift = 0.05;                                                 % [-] Shift in the wing position as a fraction of the fuselage length
Aircraft.Name = obj.Aircraft.Name;                                         % [-] Aircraft name

%% Define the assumptions made for the longitudinal control and stability 
% analysis

% Aerodynamic parameters
Aero.LandingAngle = 10;                                                    % [deg] Landing angle of attack
Aero.AOA = [0 Aero.LandingAngle];                                          % [deg] Angles of attack
Aero.Ice = 0.73;                                                           % [%] Percentage reduction from the initial value, obtained from AGARD paper CP-160, ice reduction on the tail of a Fokker F28
Aero.FlapCorrection = 26/30;                                               % [-] Obert VLM flap correction factor, for a single-slotted flap
Aero.Eta = 0.95;                                                           % [-] Eta
Aero.RY = 0.36;                                                            % [-] Non dimensional radii of fyration. Raymer Table 16.1
Aero.FlapDeflection.Takeoff = 15;                                          % [deg] Geometric flap deflection during take-off
Aero.FlapDeflection.Cruise = 0;                                            % [deg] Geometric flap deflection during cruise
Aero.FlapDeflection.Landing = 42;                                          % [deg] Geometric flap deflection during landing
Aero.SlatDeflection.Takeoff = 10;                                          % [deg] Geometric slat deflection during take-off
Aero.SlatDeflection.Cruise = 0;                                            % [deg] Geometric slat deflection during cruise
Aero.SlatDeflection.Landing = 25;                                          % [deg] Geometric flap deflection during landing

% Aircraft parameters
Aircraft.Altitude.Landing = 2;                                             % [m] Landing altitude
Aircraft.Altitude.Takeoff = 15;                                            % [m] Take-off altitude
Aircraft.PitchRate.Takeoff = 1.5;                                            % [deg/s] Pitch rate during take-off
Aircraft.PitchRate.Landing = 1.5;                                            % [deg/s] Pitch rate during landing
Aircraft.MaxElevator = 15;                                                 % [deg] Maximum elevator up deflection
Aircraft.Flap.ChordRatio = 0.25;                                           % [-] Flap to wing chord ratio
Aircraft.Flap.SpanRatio = 0.6;                                             % [-] Flap to wing span ratio
Aircraft.Slat.ChordRatio = 0.05;                                           % [-] Slat to wing chord ratio
Aircraft.Flap.Chord = Aircraft.Flap.ChordRatio*Wing.FrontWing.RootChord;             % [m] Flap chord 
Aircraft.Slat.Chord = Aircraft.Slat.ChordRatio*Wing.FrontWing.RootChord;             % [m] Slat chord
Aircraft.Flap.Span = Wing.Span*Aircraft.Flap.SpanRatio;                    % [m] Flap span
Aircraft.ElevatorHinge = 1-obj.Controller.getSetting('ElevatorChordCoeff');% [%] x-coordinate of elevator hinge
Aircraft.CanavatorHinge = 0.8;                                             % [%] x-coordinate of canavator hinge

% Define the flap type
% FHA = Fixed Hinge Type A
% FHB = Fixed Hinge Type B
% TOFPA = Typical Optimum Flap Position A
% TOFPB = Typical Optimum Flap Position B
% DSFE = Double Slotted with Flap Extension
% FFX = Fowler Fixed Vane
% FFE = Fowler Flap Extension
Aircraft.FlapType = 'DSFE';                                                % [-] High-lift device system

%% Determine input dependent aerodynamic and aircraft parameters

% Obtain the cruise altitude
CruiseAltitude = obj.Aircraft.Requirements.Altitude;                       % [m] Cruise altitude
SeaLevelAtmosphere = Atmosphere(0);                                        % [-] Obtain sea level atmosphere
CruiseAtmosphere = Atmosphere(CruiseAltitude);                             % [-] Obtain cruise level atmosphere

% Aerodynamic parameters
Aero.Gravity = SeaLevelAtmosphere.Gravity;                                 % [m/s^2] Gravity acceleration
Aero.Density.SeaLevel = SeaLevelAtmosphere.Density;                        % [kg/m^3] Air density at sea level
Aero.SpeedOfSound.SeaLevel = SeaLevelAtmosphere.SpeedOfSound;              % [m/s] Speed of sound at sea level
Aero.SpeedOfSound.Cruise = CruiseAtmosphere.SpeedOfSound;                  % [m/s] Speed of sound at cruise altitude
Aero.Density.Cruise = CruiseAtmosphere.Density;                            % [k/m^3] Air density at cruise altitude
Aero.Mach.Cruise = obj.Aircraft.Requirements.CruiseMach;                   % [-] Cruise Mach
Aero.CL.Landing = obj.Aircraft.PerformanceParameters.CLmaxLanding;         % [-] Landing lift coefficient
Aero.CL.Takeoff = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;         % [-] Take-off lift coefficient

% Determine the velocities
Aero.Velocity.Cruise = Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise;          % [m/s] Cruise velocity
Aero.Velocity.VS.Landing = sqrt((Class2Results.MTOMMission.EndCruiseMass*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(1.13*Aero.CL.Landing)));      % [m/s] Stall landing velocity
Aero.Velocity.VS.Takeoff = sqrt((Class2Results.MTOMMission.InitialCruiseMass*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(1.13*Aero.CL.Takeoff)));  % [m/s] Stall take-off velocity

% Aircraft parameters
Aircraft.CGMax = Class2Results.MTOMMission.CGmax;                          % [-] Forward cg position
Aircraft.CGMin = Class2Results.MTOMMission.CGmin;                          % [-] Aft cg position
Aircraft.CruiseMass = Class2Results.MTOMMission.InitialCruiseMass;         % [kg] Cruise mass

% Obtain the number of engines
if isfield(obj.Aircraft.Parts,'Engine1') == 1 && ...
   isfield(obj.Aircraft.Parts,'Engine2') ~= 1     
    Aircraft.NumberOfEngines = 1;
% Check if two engines exist    
elseif isfield(obj.Aircraft.Parts,'Engine1') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine2') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine3') ~= 1
    Aircraft.NumberOfEngines = 2;
% Check if three engines exist       
elseif isfield(obj.Aircraft.Parts,'Engine1') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine2') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine3') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine4') ~= 1
   Aircraft.NumberOfEngines = 3;
% Check if four engines exist   
elseif isfield(obj.Aircraft.Parts,'Engine1') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine2') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine3') == 1 && ...
       isfield(obj.Aircraft.Parts,'Engine4') == 1
   Aircraft.NumberOfEngines = 4;
end

% Determine the values for KN, LN and ZT
% KN is a factor which depends on the vertical position of the engine w.r.t. to LEMAC
% LN is a factor which depends on the longitudinal position of the engine
% ZT is the vertical distance of the thrust vector w.r.t. the cg
if Aircraft.NumberOfEngines == 2
    Engine1 = obj.Aircraft.Parts.Engine1;
    Engine2 = obj.Aircraft.Parts.Engine2;
    % First engine
    if Engine1.Position(1) - LEMAC <= 0
        Aircraft.KN1 = -4.0;
    else
        Aircraft.KN1 = -2.5;
    end
    % Second engine
    if Engine2.Position(1) - LEMAC <= 0
        Aircraft.KN2 = -4.0;
    else
        Aircraft.KN2 = -2.5;
    end 
    Aircraft.LN1 = Engine1.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN2 = Engine2.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.ZT1 = Aircraft.CGMax(3) - Engine1.Position(3);
    Aircraft.ZT2 = Aircraft.CGMax(3) - Engine2.Position(3);
elseif Aircraft.NumberOfEngines == 3
    Engine1 = obj.Aircraft.Parts.Engine1;
    Engine2 = obj.Aircraft.Parts.Engine2;
    Engine3 = obj.Aircraft.Parts.Engine3;
    % First engine
    if Engine1.Position(1) - LEMAC <= 0
        Aircraft.KN1 = -4.0;
    else
        Aircraft.KN1 = -2.5;
    end
    % Second engine
    if Engine2.Position(1) - LEMAC <= 0
        Aircraft.KN2 = -4.0;
    else
        Aircraft.KN2 = -2.5;
    end    
    % Third engine
    if Engine3.Position(1) - LEMAC <= 0
        Aircraft.KN3 = -4.0;
    else
        Aircraft.KN3 = -2.5;
    end  
    Aircraft.LN1 = Engine1.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN2 = Engine2.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN3 = Engine3.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.ZT1 = Aircraft.CGMax(3) - Engine1.Position(3);
    Aircraft.ZT2 = Aircraft.CGMax(3) - Engine2.Position(3);
    Aircraft.ZT3 = Aircraft.CGMax(3) - Engine3.Position(3);
elseif Aircraft.NumberOfEngines == 4
    Engine1 = obj.Aircraft.Parts.Engine1;
    Engine2 = obj.Aircraft.Parts.Engine2;
    Engine3 = obj.Aircraft.Parts.Engine3;    
    Engine4 = obj.Aircraft.Parts.Engine4;    
    % First engine
    if Engine1.Position(1) - LEMAC <= 0
        Aircraft.KN1 = -4.0;
    else
        Aircraft.KN1 = -2.5;
    end
    % Second engine
    if Engine2.Position(1) - LEMAC <= 0
        Aircraft.KN2 = -4.0;
    else
        Aircraft.KN2 = -2.5;
    end    
    % Third engine
    if Engine3.Position(1) - LEMAC <= 0
        Aircraft.KN3 = -4.0;
    else
        Aircraft.KN3 = -2.5;
    end  
    % Fourth engine
    if Engine4.Position(1) - LEMAC <= 0
        Aircraft.KN4 = -4.0;
    else
        Aircraft.KN4 = -2.5;
    end      
    Aircraft.LN1 = Engine1.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN2 = Engine2.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN3 = Engine3.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.LN4 = Engine4.Position(1) - LEMAC + 0.25*MAC;
    Aircraft.ZT1 = Aircraft.CGMax(3) - Engine1.Position(3);
    Aircraft.ZT2 = Aircraft.CGMax(3) - Engine2.Position(3);
    Aircraft.ZT3 = Aircraft.CGMax(3) - Engine3.Position(3);
    Aircraft.ZT4 = Aircraft.CGMax(3) - Engine4.Position(3);
end

% Determine the contribution of the nacelle on the pitching moment
if Aircraft.CGMax(3) -  obj.Aircraft.Parts.Engine1.Position(3) >= 0
    Aero.Nacelle.CMac = -0.05;
elseif Aircraft.CGMax(3) -  obj.Aircraft.Parts.Engine1.Position(3) < 0
    Aero.Nacelle.CMac = 0.02;
end

% Determine the minimum and maximum absolute shift in the wing position
WingShift = Aircraft.WingShift * Fuselage.Length;
WingPositions = [Wing.Position(1)-WingShift Wing.Position(1) Wing.Position(1)+WingShift];

% Rewrite to the corresponding number of data points
WingPositionsfirst = WingPositions(1):(WingPositions(2)-WingPositions(1))/length(Aircraft.AreaRatio)*2:WingPositions(2);
WingPositionssecond = WingPositions(2):(WingPositions(3)-WingPositions(2))/length(Aircraft.AreaRatio)*2:WingPositions(3);
Aircraft.WingPositions = [WingPositionsfirst WingPositionssecond]';

% Obtain the gravity
Atmos = Atmosphere(obj.Aircraft.Requirements.Altitude);

% Obtain the engine thrust
EngineThrust = obj.Aircraft.Parts.Engine1.Thrust/Atmos.Gravity;

% Determine the aircraft thrust
Aero.ThrustWeight = (EngineThrust*Aircraft.NumberOfEngines)/Class2Results.MTOMMission.MTOM;

%% Define the design lift coefficients of the stabilizing surface(s)

if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1

    % Determine the tail lift coefficient. Torenbeek Eq. E-21.
    CLh = obj.Controller.getSetting('CLhmax');
    
    % Ice accretion reduces the design lift coefficient. Based on AGARD
    % papaer, the lift coefficient with icing conditions is 73% of the
    % initial value with zero elevator deflection.
    Aero.CLh = CLh*Aero.Ice;
       
end
    
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 

    % A fixed canard surface is assumed
    CLc = obj.Controller.getSetting('CLcmax');
      
    % Determine the maximum obtainable lift coefficient with ice simulation
    Aero.CLc = CLc*Aero.Ice;  
    
end

% Define the number of stabilizing surfaces
Aircraft.nSurfaces = 1;


%% Define velocity

% Determine the rotation velocities
Aero.Velocity.VR.Takeoff = Aero.Velocity.VS.Takeoff*1.05;                 % [m/s] Rotation take-off velocity
Aero.Velocity.VR.Landing = Aero.Velocity.VS.Landing*1.05;                 % [m/s] Rotation landing velocity

% Determine the landing and take-off Mach numbers
Aero.Mach.Landing = Aero.Velocity.VS.Landing/SeaLevelAtmosphere.SpeedOfSound;
Aero.Mach.Takeoff = Aero.Velocity.VS.Takeoff/SeaLevelAtmosphere.SpeedOfSound;

% Determine the velocities at the tail
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1

    % Obtain the stabilizer configuration
    StabilizerConfiguration = obj.Controller.getSetting('StabilizerConfiguration');
    if strcmp(StabilizerConfiguration,'FuselageMounted') == 1
        Aero.VhV = 0.85;
    elseif strcmp(StabilizerConfiguration,'FinMounted') == 1
        Aero.VhV = 0.95;
    elseif strcmp(StabilizerConfiguration,'T-Tail') == 1
        Aero.VhV = 1;
    end
    
    Aero.Velocity.Vh.Landing = Aero.Velocity.VR.Landing*Aero.VhV;
    Aero.Velocity.Vh.Takeoff = Aero.Velocity.VR.Takeoff*Aero.VhV;  
    
end

% Determine the velocities at the tail    
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 

    % The value for VcV is always 1, independent of the configuration
    Aero.VcV = 1;
   
    Aero.Velocity.Vc.Landing = Aero.Velocity.VR.Landing*Aero.VcV;
    Aero.Velocity.Vc.Takeoff = Aero.Velocity.VR.Takeoff*Aero.VcV;
    
end


%% Make .plots directory

% Check if plot directory for PPStability already exists
slash = filesep;
dirName = ['.plots' slash 'PPStability'];
if ~exist(dirName,'dir');
    mkdir(dirName);
end

end
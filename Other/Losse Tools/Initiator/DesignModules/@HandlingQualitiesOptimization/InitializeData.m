function [AircraftData, Aero] = InitializeData(obj)
%--------------------------------------------------------------------------
% In this MATLAB script assumptions are made, which are required in the
% longitudinal stability and control analysis. Also input dependent
% parameters are calculated within this script. 
%
% Written by: Quinten Jansen (2014)
% Recoded by: MFM Hoogreef (2015)
% Modified and corrected by: Malcom Brown (2016)
%--------------------------------------------------------------------------

Wing = obj.Aircraft.findPart('MainWing');
WingArea = Wing.Area;

Class2WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
AircraftData.WeightResults = Class2WeightResults;

% Determine the LEMAC and the MAC of the wing
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

Aero.SM.Unaug = 0.05;                                                            % [-] Static stability margin
Aero.SM.SAS = -0.05;

AircraftData.DataPoints = 4;                                               % [-] Number of data points
AircraftData.AreaRatio = linspace(0,0.8,AircraftData.DataPoints);          % [-] Tail to wing area ratio
AircraftData.RandomString = randstr(10);                                   % [-] Random string used for file names
AircraftData.WingShift = 0.05;                                             % [-] Shift in the wing position as a fraction of the fuselage length

Aero.Ice = 0.73;                                                           % [-] Correction to max tail lift due to ice, obtained from AGARD paper CP-160, ice reduction on the tail of a Fokker F28
Aero.Eta = 0.95;                                                           % [-] Eta
Aero.RY = 0.36;                                                            % [-] Non dimensional radii of gyration. Raymer Table 16.1
Aero.FlapDeflection.Takeoff = 10;                                          % [deg] Geometric flap deflection during take-off
Aero.FlapDeflection.Landing = 40;                                          % [deg] Geometric flap deflection during landing
Aero.SlatDeflection.Takeoff = 10;                                          % [deg] Geometric slat deflection during take-off
Aero.SlatDeflection.Landing = 25;                                          % [deg] Geometric flap deflection during landing

AircraftData.FlareAltitude = 2;                                             % [m] Landing altitude
AircraftData.Flap.SpanRatio = 0.6;                                         % [-] Flap to wing span ratio
AircraftData.Flap.EtaIn = 0.1;                                             % [-] Span ratio of flap beginning
AircraftData.Flap.EtaOut = 0.7;                                            % [-] Span ratio of flap end
AircraftData.Flap.ChordRatio = 0.25;                                       % [-] Ratio of the wing chord that is flapped
AircraftData.Flap.Span = Wing.Span*AircraftData.Flap.SpanRatio;            % [m] Flap span

% Define the flap type
% DSFE = Double Slotted Fowler Extension
AircraftData.FlapType = 'DSFE';                                            % [-] High-lift device system type (currently only DSFE implemented)

CruiseAltitude = obj.Aircraft.Requirements.Altitude;                       % [m] Cruise altitude
SeaLevelAtmosphere = Atmosphere(0);                                        % [-] Obtain sea level atmosphere
CruiseAtmosphere = Atmosphere(CruiseAltitude);                             % [-] Obtain cruise level atmosphere

Aero.Gravity = SeaLevelAtmosphere.Gravity;                                 % [m/s^2] Gravity acceleration
Aero.Density.SeaLevel = SeaLevelAtmosphere.Density;                        % [kg/m^3] Air density at sea level
Aero.SpeedOfSound.SeaLevel = SeaLevelAtmosphere.SpeedOfSound;              % [m/s] Speed of sound at sea level
Aero.SpeedOfSound.Cruise = CruiseAtmosphere.SpeedOfSound;                  % [m/s] Speed of sound at cruise altitude
Aero.Density.Cruise = CruiseAtmosphere.Density;                            % [k/m^3] Air density at cruise altitude
Aero.Mach.Cruise = obj.Aircraft.Requirements.CruiseMach;                   % [-] Cruise Mach number
Aero.CL.Clean = obj.Aircraft.PerformanceParameters.CLmaxClean;             % [-] CLmax in clean condition
Aero.CL.Landing = obj.Aircraft.PerformanceParameters.CLmaxLanding;         % [-] CLmax in landing flap condition
Aero.CL.Takeoff = obj.Aircraft.PerformanceParameters.CLmaxTakeOff;         % [-] CLmax in takeoff flap condition

Aero.Velocity.VS.Landing = sqrt((Class2WeightResults.HarmonicMission.OEM*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(Aero.CL.Landing)));      % [m/s] Stall landing velocity
Aero.Velocity.VS.Takeoff = sqrt((Class2WeightResults.HarmonicMission.MTOM*SeaLevelAtmosphere.Gravity/WingArea)*(2/SeaLevelAtmosphere.Density)*(1/(Aero.CL.Takeoff)));     % [m/s] Stall take-off velocity
Aero.Velocity.VR.Takeoff = Aero.Velocity.VS.Takeoff*1.05;                   % [m/s] Rotation take-off velocity
Aero.Velocity.VR.Landing = Aero.Velocity.VS.Landing*1.05;                   % [m/s] Rotation landing velocity
AircraftData.PitchRate.Takeoff = obj.Controller.getSetting('thetarotation')*2*Aero.Velocity.VR.Takeoff/Wing.meanAeroChord;                                            % [rad/s] Pitch rate during take-off
AircraftData.PitchRate.Landing = obj.Controller.getSetting('thetarotation')*2*Aero.Velocity.VR.Landing/Wing.meanAeroChord;                                            % [rad/s] Pitch rate during landing

AircraftData.CGMin = Class2WeightResults.CGfly(1,:);                       % [-] Aft cg position
AircraftData.CGMax = Class2WeightResults.CGfly(2,:);                       % [-] Forward cg position

EngineParts = obj.Aircraft.findPart('Engine',true);
AircraftData.NumberOfEngines = length(EngineParts);

% Determine the values for KN, LN and ZT: Torenbeek
for i = 1:AircraftData.NumberOfEngines
    switch EngineParts{i}.Location
        case obj.Aircraft.Parts.MainWing.Name
            AircraftData.KN(i) = -4.0;
            
        case obj.Aircraft.Parts.Fuselage.Name
            AircraftData.KN(i) = -2.5;
        case obj.Aircraft.Parts.VerticalStabiliser.Name
            AircraftData.KN(i) = -1.5;         % this is assumed since the nacelle contribution will be lessened compared to fuselage mounted since it is blanketed by the fuselage (tri-engine) 
    end
    
    if LEMAC + 0.25*MAC >= EngineParts{i}.Position(1)
        AircraftData.LN(i) = LEMAC + 0.25*MAC - EngineParts{i}.Position(1);
    else
        AircraftData.LN(i) = ((LEMAC + 0.25*MAC)-(EngineParts{i}.Position(1)+EngineParts{i}.Length));
    end
    
    AircraftData.ZT(i) = AircraftData.CGMax(3) - EngineParts{i}.Position(3);
    AircraftData.EngineDiameter(i) = EngineParts{i}.Diameter;
    AircraftData.EngineThrust(i) = EngineParts{i}.Thrust;
end

% Determine the contribution of the nacelle on the pitching moment
if AircraftData.CGMax(3) -  EngineParts{1}.Position(3) >= 0
    Aero.CMac.Nacelle = -0.05;
elseif AircraftData.CGMax(3) -  EngineParts{1}.Position(3) < 0
    Aero.CMac.Nacelle = 0.02;
end

AircraftData.EngineType = EngineParts{1}.Type;
AircraftData.EngineLocation = EngineParts{1}.Location;
WingThrustResults = obj.Controller.getModuleResults('WingThrustLoading');
Aero.ThrustWeight = WingThrustResults.TW;

% Determine the max lift coefficient of the tail dependent on the type of controll of the tail
% Third year aerospace systems controllability slides
switch lower(obj.Controller.getSetting('TailControl'))
    case 'adjustable'
        Aero.CLh = -0.8;         
    case 'full moving'
        Aero.CLh = -1.0;
    case 'fixed'
        Aero.CLh = -0.35*obj.Controller.getSetting('HorizontalTailAspectRatio')^(1/3);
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
end

% Define the number of stabilizing surfaces
if strcmpi(obj.Aircraft.Type,'Conventional') || strcmpi(obj.Aircraft.Type,'Canard') ||...
        strcmpi(obj.Aircraft.Type,'Bizjet')
    AircraftData.nSurfaces = 1;
elseif strcmpi(obj.Aircraft.Type,'ThreeSurface')
    AircraftData.nSurfaces = 2;
end

Aero.Velocity.VR.Takeoff = Aero.Velocity.VS.Takeoff*1.05;                   % [m/s] Rotation take-off velocity
Aero.Velocity.VR.Landing = Aero.Velocity.VS.Landing*1.05;                   % [m/s] Rotation landing velocity
Aero.Mach.Landing = Aero.Velocity.VS.Landing/SeaLevelAtmosphere.SpeedOfSound;
Aero.Mach.Takeoff = Aero.Velocity.VS.Takeoff/SeaLevelAtmosphere.SpeedOfSound;

end



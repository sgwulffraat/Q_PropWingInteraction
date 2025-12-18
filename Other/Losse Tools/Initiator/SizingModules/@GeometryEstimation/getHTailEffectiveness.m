function [HTeffData] = getHTailEffectiveness(obj, FlightConditions, WingApex)
%% Function Description
% This function determines the horizontal stabilizer effectiveness, for 
% conventional & unconventional horizontal stabilizers. This parameter is a
% combination of the tail volume coefficient, multiplied with the
% corresponding lift gradient of the horizontal stabilizer. 

% Furthermore, this function also calculates the maximum lift coefficient
% for the ducted fan system (DFS) for the DUUC.

% NOTE that a seperate setting is implemented to check whether the pylon
% area should be included in the calculation or not. If the PylonAreaMode
% is "on", the horizontal surface area of the DUUC ducted fans can be 
% reduced

% Nick van den Dungen (2016-2017)

%% Engine Input
EngineParts = obj.Aircraft.findPart('Engine',true);
engineCount = length(EngineParts);

%% Wing Input
Vh      = obj.Controller.getSetting('HorizontalTailVolumeCoefficient');     % Horizontal tail volume coefficient    [-]
Mach    = obj.Aircraft.Requirements.CruiseMach;                             % Cruise Mach Number                    [-]

Wing    = obj.Aircraft.Parts.MainWing;
Wingeq  = Wing.equivalentWing;

if isempty(WingApex)
    WingApex = Wing.Position(1);
end

%% Planar Wing CL_alpha

% Get horizontal tail plane
HTailParts = obj.Aircraft.findPart('HorizontalTail',true);
if ~isempty(HTailParts)
        
    % Get Horizontal Tail
    N = length(HTailParts);
    if N>1
        error('This code does not work anymore as only one HTpart is assumed...');
    end
    HT     = HTailParts{1};         % [-]       Horizontal tail object
    HTeq   = HT.equivalentWing;     % [-]       Equivalent horizontal tail object
    Sh     = HTeq.S;                % [m^2]     Horizontal trapezoidal surface area
    AR     = HTeq.AR;               % [-]       Aspect ratio
       
    % Get CLalpha of the horizontal tail [-]
    [CLalpha] = getCLaPlanarWing(HT);
    
    % Determine tail arm [n]
    [HTailArm, ~, ~] = GeometryEstimation.getTailArm(obj,WingApex);

    % Check horizontal tail volume coefficient [-]
    Vh = (Sh*HTailArm)/(Wingeq.S*Wingeq.MAC); 
   
    % No additional effects on CLalpha, so the CLaFactor = 1.00
    CLaFactor = 1.00;
    
end

%% Ducted Fan System CL_alpha
VTailParts = obj.Aircraft.findPart('VerticalTail',true);

% if strcmp(obj.Aircraft.Type, 'DUUC')
if strcmpi(EngineParts{1}.Type,'DuctedFan') && isempty(HTailParts) && isempty(VTailParts)
    % Pylon object 
    Pylon = EngineParts{1}.Pylon;
       
    % Check input
    if strcmp(FlightConditions, 'Design')
        FlightModeInit = FlightConditions;
        FlightConditions = [];
        FlightConditions.FlightMode = FlightModeInit;
    end
        
    % Check if OEI is a field
    % NOTE that for the 'Design' conditions, it is assumed that the
    % aircraft will be sized with the One-Engine-Inoperative condition
    if ~isfield(FlightConditions, 'OEI') 
        if strcmp(FlightConditions.FlightMode, 'Design')
            FlightConditions.OEI = true;
        else
            FlightConditions.OEI = false;
        end
    end

    % Set initial flight made (in case you do an OEI analysis)
    FlightModeInit = FlightConditions.FlightMode;
    
    for i = 1:engineCount
        % Get duct and its properties
        Duct            = EngineParts{i}.Nacelle;                       % [-]       Duct object
        RevProperties   = getRevProperties(Duct);                       % [-]       Revolution properties
        AR(i)         	= RevProperties.ARmean;                         % [-]       Duct aspect ratio, required for CL_alpha analysis
        Sh1(i)          = RevProperties.Sproj;                          % [m^2]     Horizontal projected surface area of ONE duct
        ShP(i)          = GeometryEstimation.getPylonCleanArea(obj);    % [m^2]     Horizontal projected surface area of ONE pylon
        if FlightConditions.OEI
            % Compute CL-alpha of a ducted fan system for OEI, therfore only ONE engine is computed with PowerOff settings         
            FlightConditions.FlightMode = 'PowerOff';
            FlightConditions.OEI = false;                                       % The next engine should NOT be done for PowerOff
        end
        % Get CLalpha of one ducted fan system
        CLaData                 = getCLaSingleDFS(FlightConditions, Sh1(i), AR(i)); 
        CLalpha1(i)             = CLaData.CLaSingleDFS;
        CLaFactors(i)           = CLaData.CLaFactor;
        CLaRingWing(i)          = CLaData.CLaRingWing;
        ThrustCoefficient(i)    = CLaData.Tc;
        % Reset FlightMode
        FlightConditions.FlightMode = FlightModeInit;
    end
    
    % Total horizontal projected surface area of all the ducts and pylons
    % [m^2]
    ShDFS   = sum(Sh1);
    ShPylon = sum(ShP);
    
    % Average CL-alpha of a ducted fan sytem (so for ALL ducts)
    CLalphaDFS  = mean(CLalpha1);
     
    % Determine tail arms [m]
    [HTailArm, ~, PylonArm] = GeometryEstimation.getTailArm(obj,WingApex);

    % Check horizontal tail volume coefficient
    % NOTE that the DUUC has 2 ducted fans, so included that for the
    % projected surface area computation
    VhDFS = (ShDFS*HTailArm)/(Wingeq.S*Wingeq.MAC);
    
    % Make results in struct
    HTeffData.CLaSingleDFS  = CLalpha1;
    HTeffData.CLaFactor     = CLaFactors;
    HTeffData.CLaRingWing   = CLaRingWing;
    HTeffData.Tc            = ThrustCoefficient;
    
    % CL-alpha of ALL pylons [-]
    CLaPylon    = getCLaPlanarWing(Pylon);    
    
    % Check horizontal tail volume coefficient for the pylons
    % NOTE that the DUUC has 2 ducted fans, so included that for the
    % projected surface area computation
    VhPylon = (ShPylon*PylonArm)/(Wingeq.S*Wingeq.MAC);
    
    % Setting to determine whether the pylon should be included in the
    % computation of the HTailEffectiveness
    PylonStabilityMode = obj.Controller.Settings.pylonstabilitymode;
    if ~PylonStabilityMode
        ShPylon = 0;
        VhPylon = 0;
    end
    
    % Total Values
    Sh = ShDFS + ShPylon;                                   % [m^2]     Add both areas
    Vh = VhDFS + VhPylon;                                   % [-]       Add the volume coefficients
    CLalpha = CLalphaDFS*ShDFS/Sh + CLaPylon*ShPylon/Sh;    % [-]       Weighted average of the CL_alpha of the DFS and pylons

    %% Maximum Lift Calculation for DFS
    % The approximatations in this section are acquired via the
    % experimental research done by Vikesh Harinarain    
    ARpylon     = Pylon.Span^2/ShPylon(1);     
    % Determine CLmax of the individual DFS components
    ThrustVectoringDeltaCL             = 0.20;                          % [-] Relative CL-increase factor when max thrust vectoring is applied
    CLh.RingWing                       = -1;                            % [-] Max down force CL of ring-wing, without fan
    CLh.Pylon                          = -0.35*ARpylon^(1/3);           % [-] Max down force CL of pylon
    CLh.DFS.MaxThrust.Clean            = CLh.RingWing * 2.5;            % [-] Max down force CL of ducted fan system, with max thrust setting
    CLh.DFS.MaxThrust.ThrustVectoring  = CLh.DFS.MaxThrust.Clean * (1+ThrustVectoringDeltaCL);
    CLh.DFS.Idle.Clean                 = CLh.RingWing * 1.0;            % [-] Max down force CL of ducted fan systen, with idle thrust setting
    CLh.DFS.Idle.ThrustVectoring       = CLh.DFS.Idle.Clean * (1+ThrustVectoringDeltaCL);
    % Weighted average of total DFS max lift coefficient, included DFS
    % with correct thrust setting, and pylon lift coefficients
%     CLh.MaxThrust  = (CLh.DFS.MaxThrust.ThrustVectoring*sum(ShDFS)+CLh.Pylon*sum(ShPylon))/Sh;
%     CLh.Idle       = (CLh.DFS.Idle.ThrustVectoring*sum(ShDFS)+CLh.Pylon*sum(ShPylon))/Sh;

    % NOTE: with the current analytical models it is impossible to know how
    % much lift the pylon inside the DFPE will generate, during maxthrust and
    % idle configuration, because of the interations between the
    % duct-pylon-fan. Therefore it is assumed that in the critical
    % conditions (trim @Stall and @TakeOffRotation) the maximum lift
    % coefficient is dominated by the ducted fan system. Later in
    % HorizontalStabilityEstimation the TOTAL horizontal projected surface area
    % is used: Sh = ShDFS+ShPylon, in combination with following stated maximum
    % lift coefficients.
    CLh.MaxThrust  = CLh.DFS.MaxThrust.ThrustVectoring; % No pylon effectiveness
    CLh.Idle       = CLh.DFS.Idle.ThrustVectoring;      % No pylon effectiveness
    
%     % Determine stall angles
%     CL0.DFS         = 0; % Symmetric duct design, so at AoA=0 the lift=0
%     CL0.Pylon       = 0; % Symmetric pylon design, so at AoA = 0 the lift=0
%     AoA_Stall.DFS   = (CLh.DFS.Idle.ThrustVectoring- CL0.DFS)/CLalphaDFS;   % [rad]
%     AoA_Stall.Pylon = (CLh.Pylon- CL0.Pylon)/CLaPylon;                      % [rad]
%     % The pylon will stall way earlier then the DFS, so compute the total
%     % lift at stall based on the pylon stall angle
%     CLstall.DFS     = CL0.DFS + CLalphaDFS*AoA_Stall.Pylon;
%     CLstall.Pylon   = CL0.Pylon + CLaPylon*AoA_Stall.Pylon;
%     
%     % Determine total lift at the stall angle of the pylon
%     CLh.Idle = (CLstall.DFS*sum(ShDFS) + CLstall.Pylon*sum(ShPylon))/Sh;
   
end

%% Horizontal Tail Effectiveness
HTailEffectiveness = Vh * CLalpha;
obj.Aircraft.PerformanceParameters.HTailEffectiveness = HTailEffectiveness;

% Make DataStruct
HTeffData.AspectRatio           = AR;
HTeffData.HTailEffectiveness    = HTailEffectiveness;
HTeffData.TailVolume            = Vh;
HTeffData.WingArea              = Wingeq.S;
HTeffData.TailArea              = Sh;
HTeffData.MAC                   = Wingeq.MAC;
HTeffData.TailArm               = HTailArm;
HTeffData.CLalpha               = CLalpha;
if strcmpi(EngineParts{1}.Type,'DuctedFan') && isempty(HTailParts) && isempty(VTailParts)
    HTeffData.VhDFS             = VhDFS;
    HTeffData.VhPylon           = VhPylon;
    HTeffData.ShDFS             = Sh1;
    HTeffData.ShPylon           = ShP;
    HTeffData.TailArmDFS        = HTailArm;
    HTeffData.TailArmPylon      = PylonArm;
    HTeffData.CLaPylon          = CLaPylon;
    HTeffData.ThrustVectoringDeltaCL = ThrustVectoringDeltaCL;
    HTeffData.CLh               = CLh;
    HTeffData.PylonAspectRatio  = ARpylon;
end

%% FUNCTION: CL-alpha of Planar Wing

function [CLalpha] = getCLaPlanarWing(Wing)
    
    if strcmp(Wing.Name, 'Pylon')
        % NOTE that for this method you need BOTH pylons, to represent a
        % "horizontal-tail"
        WingEq.AR       = (Wing.Span*2)^2/(Wing.Area*2);
        WingEq.Taper    = Wing.Tapers;
        SweepsLE   = Wing.Sweeps(0); 
    else
        % Make equivalent wing object
        WingEq = Wing.equivalentWing;
        SweepsLE = Wing.SweepsLE;
    end
    
    % DATCOM method for CLalpha
    if WingEq.AR > 4
        k = 1 + ((8.2-2.3*SweepsLE)-(0.22-0.153*SweepsLE)*WingEq.AR)/100; 
    else
        k = 1 + (1.87-0.000233*SweepsLE)*WingEq.AR/100;
    end
    SweepsHalf= atand(tand(SweepsLE)-(1/WingEq.AR)*((1-WingEq.Taper)/(1+WingEq.Taper)));
    
    % Assume ideal lift gradient for a 2D tail airfoil
    Cla2D = 2*pi;
    
    CLalpha = (Cla2D*k*WingEq.AR)/(2+sqrt(WingEq.AR^2*(1-Mach^2)/k^2*(1+(tand(SweepsHalf))^2/(1-Mach^2))+4)); 
   
end % End of getCLaPlanarWing function

%% FUNCTION: CL-alpha of Ducted Fan Systems
% This function is used to determine the lift curve slope of axi-symetric
% ducted fan systems (DFS).

% NOTE that this function includes the effect of propeller on/off
% configurations

function [CLaData] = getCLaSingleDFS(FlightConditions, ShSingle, ARduct)
    
    % Assume ideal lift gradient for a 2D duct airfoil
    Cla2D = 2*pi;
    
    % Determine CLa of a ring wing
    % Model by Weissinger, best model for ring wings, well validated
    % Bas3ed on thesis of Vikesh Harinarain (2016)
    lambda      = 1/ARduct;
    zeta_W      = 1/(1+lambda*(pi/2)+lambda*atan(1.2*lambda));
    CLaRW       = (pi/2)*zeta_W*Cla2D;
       
    % The CLa of a DFS depends on the power setting. The following values
    % are educated guesses on the scaling factor, based on research done by
    % Mort & Gamse, and Grunwald & Goodson 
    % Based on thesis of Vikesh Harinarain (2016)    
    switch FlightConditions.FlightMode
        case 'PowerOff'
            % This corresponds with the engine out configuration, and therefore is the same as the CLa of a ring-wing
            CLaFactor1 = 1.00;
            Tc = 0;
        case 'Design'
            % The DFS is sized based on this setting
            CLaFactor1 = obj.Controller.getSetting('CLaDFSfactorDesign');
        case {'TakeOff', 'Climb', 'Cruise', 'Landing'}
            % For detailed analysis, such as HorizontalStabilityEstimation,
            % you want to have a detailed understanding of the CLaFactor
            K               = 0.20;                                             % [-]       Correlation factor between CLaDFS and Tc
            Airspeed        = FlightConditions.Airspeed;                        % [m/s]     Airspeed
            Altitude        = FlightConditions.Altitude;                        % [m]       Altitude
            [~,~,~,AirDensity] = atmosisa(Altitude);                            % [kg/m^3]  Air density 
            PropMode        = strcat([FlightConditions.FlightMode,'PropEfficiency']);     % Propeller mode which corresponds to the flight mode 
            PropEfficiency  = obj.Aircraft.PerformanceParameters.(PropMode);    % [-]       Propeller efficiency
            Power           = obj.Aircraft.Parts.Engine1.Power;                 % [W]       Shaft power of a single gasturbine
            Thrust          = PropEfficiency*Power/Airspeed;                    % [N]       Propeller thrust 
            Tc              = Thrust/(0.5*AirDensity*Airspeed^2*ShSingle);      % [-]       Thrust coefficient        
            CLaFactor1      = 1+K*Tc;                                           % [-]       Correction factor for the CLa, depending on propeller thrust setting
    end
    
    if isnan(CLaFactor1)
        CLaFactor1 = 1;
    end
    
    % CLalpha of one ducted fan system
    CLaSingleDFS = CLaRW * CLaFactor1;
    
    % Get Results struct
    CLaData.CLaSingleDFS    = CLaSingleDFS;
    CLaData.CLaRingWing     = CLaRW;
    CLaData.CLaFactor       = CLaFactor1;
    if strcmp(FlightConditions.FlightMode, 'Design')
        CLaData.Tc          = 0;
    else
        CLaData.Tc          = Tc;
    end
   
                
end % End of getCLaDFS function

end % End of getHTailEffectivenss.m




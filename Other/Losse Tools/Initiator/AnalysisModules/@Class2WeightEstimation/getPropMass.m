function [Mass] = getPropMass(obj, Method)
%% Function Description
% This function estimates the mass of the propeller, by using an emperical
% method. This is the mass of ONE propeller

% Nick van den Dungen (2016)

%% Input
EngineParts = obj.Aircraft.findPart('Engine');  % engine parts
engine      = EngineParts{1};                   % 1st engine object
propeller   = engine.Fan;                       % propeller object
motor       = engine.Motor;                     % motor object

%% Choose method
switch Method
    
    %% Torenbeek
    case 'Torenbeek'
        Neng    = length(EngineParts);                          % Number of engines                 [-]
        Nprop   = 1;                                            % Number of propellers per engine   [-]
        D       = propeller.Diameter;                           % Propeller diameter                [m]
        D       = m2ft(D,1);                                    % Propeller diameter                [ft]
        Pto     = engine.Power;                                 % Engine take off power             [W]
        Pto     = W2hp(Pto);                                    % Engine take-off power             [hp]
        Nblades = propeller.NoBlades;                           % Number of propeller blades        [-]
        
        mass    = 0.108*Nprop^0.218*(D*Pto*Nblades^0.5)^0.782;  % propeller mass                    [lb]
        Mass    = lb2kg(mass);                                  % Propeller mass                    [kg]          
        
    %% Hamilton Standard - NASA
    case 'HS-NASA'
        % R. Woroble, M.G. Mayo, Advanced General Aviation Propeller Study, 1971

        Kw      = 210;                                      % Correction factor for fiberglass-bladed, constant-speed, counterwegihted, full feathered propellers [-]
        D       = m2ft(propeller.Diameter,1);               % Propeller diameter            [ft]
        B       = propeller.NoBlades;                       % Number of blades              [-]
        % Get Activity Factor of the propeller and blades [-]
        [AF, AF_blade] = FanActivityFactor(propeller);
        N       = obj.Controller.getSetting('RPM');         % Propeller rpm                 [-]
        SHP     = W2hp(engine.Power);                       % Shaft horse power             [hp]
        M       = obj.Aircraft.Requirements.CruiseMach;     % Design Mach number            [-]
        CW      = 2.5*(SHP/N * M/D * AF_blade * B);         % Counter weight                [lb]
        
        % Propeller mass [lb]
        mass    = Kw*((D/10)^2 * (B/4)^0.7 * (AF_blade/100)^0.75 *(N*D/20000)^0.5 *(SHP/(10*D^2))^0.12 * (M+1)^0.5)+CW;
        Mass    = lb2kg(mass);                              % Propeller mass                [kg]
        
    %% Amatt 
%         W. Amatt, et al., Summary of Propeller Design Procedures and data Vol II - Structural Analysis and Blade
%         Design, Tech. Rep. (USDepartment ofCommerce -National Technical Informaiton Service (NTIS), 1973).
    case 'Amatt-alu'
        Kw      = 3.28e-6;                      % Correction factor for solid aluminium blades [-]
        % Get Activity Factor of the propeller and blades [-]
        [AF, AF_blade] = FanActivityFactor(propeller);      
        D       = m2ft(propeller.Diameter,1);   % Propeller diameter            [ft]
        Nblades = propeller.NoBlades;           % Number of blades              [-]
        mass    = Kw*AF_blade^2*D^3;            % Blade weight                  [lb]
        Mass    = lb2kg(2.0*Nblades*mass);      % Propeller mass                [kg]

    case 'Amatt-steel'
        Kw      = 4.35e-3;                      % Correction factor for solid aluminium blades [-]
        % Get Activity Factor of the propeller and blades [-]
        [AF, AF_blade] = FanActivityFactor(propeller);      
        D       = m2ft(propeller.Diameter,1);   % Propeller diameter            [ft]
        Nblades = propeller.NoBlades;           % Number of blades              [-]
        mass    = Kw*AF_blade*D^2;              % Blade weight                  [lb]
        Mass    = lb2kg(2*Nblades*mass);       % Propeller mass                [kg]
          
end % End of switch cases
    
end % End of function


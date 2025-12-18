function [Mass] = getPropMotorMass(obj, Method)
%% Function Description
% This function estimates the mass of an arbritrary turboprop engine, which
% suits the power needs of the propeller. Sizing of the turboshaft is bases
% on the take-off power requirement, which should be provided by the user.

% This is the mass of ONE motor

% Nick van den Dungen (2016)

%% Inputs
EngineParts = obj.Aircraft.findPart('Engine');      % Engine parts
Engine      = EngineParts{1};                       % 1st engine object
Pto         = Engine.Power;                         % Engine power at take-off  [W]

%% Raymer's Method
% Dry weight estimation as function of take-off power
% Raymer Table 10.4, page 224
p_raymer    = 0:1e2:6e3;                % Take-off power    [bhp]
m_raymer    = 1.67.*p_raymer.^0.803;    % Dry mass          [lbs]
l_raymer    = 4.14.*p_raymer.^0.373;    % Length            [in]
d_raymer    = 9.48.*p_raymer.^0.120;    % Diameter          [in]

% Convert results to SI units
P_raymer    = hp2W(p_raymer)/1000';     % Take-off power    [kW]  
M_raymer    = lb2kg(m_raymer)';         % Dry-mass          [kg]
L_raymer    = in2m(l_raymer)';          % Length            [m]
D_raymer    = in2m(d_raymer)';          % Diameter          [m]

% Predict mass based on actual Pto 
mraymer     = 1.67.*W2hp(Pto).^0.803;   % Dry mass          [lbs]
Mraymer     = lb2kg(mraymer);           % Dry mass          [kg]

%% Roskam's Method
% Dry weight estimation as function of take-off power
% Method is based on appriximation of linear log-log curve
% Roskam Vol-5, Figure 6.2, page 86

% Take two points on linear log-log curve
% P = [lbs, hp]
P0 = [500 1e3];
P1 = [4000 1e4];

lb_0 = P0(1); hp_0 = P0(2);
lb_1 = P1(1); hp_1 = P1(2);

% Dry weight estimation as function of take-off power,
% which is linear in log-log domain
p_roskam = 1:10:1e4;                                                % [hp]
m_roskam = lb_0*(p_roskam./hp_0).^(log(lb_1/lb_0)/log(hp_1/hp_0));  % [lbs]

% Convert results to SI units
P_roskam    = hp2W(p_roskam)/1000';     % Take-off power    [kW]  
M_roskam    = lb2kg(m_roskam)';         % Dry-mass          [kg]

% Predict mass based on actual Pto 
mroskam     = lb_0*(W2hp(Pto)./hp_0).^(log(lb_1/lb_0)/log(hp_1/hp_0));      % Dry mass          [lbs]
Mroskam     = lb2kg(mroskam);                                               % Dry mass          [kg]

%% Determine Required Mass based on Method

switch Method
    case 'Raymer'
        Mass = Mraymer;
    case 'Roskam'
        Mass = Mroskam;
end        


end % End of Function


function cases = CreateFlightCases(obj,Aero)
%% Create flight cases for the initiator
% Syntax
% cases = CreateFlightCases(obj)
% obj       = HSE module object
% cases     = 1-by-3 cell of flight cases including power setting and
%             atmospheric conditions. 

%% Aircraft part initialisation
AllEngines = obj.Aircraft.findPart('Engine');
% For now all engines are assumed equal:
E          =  AllEngines{1};

%% Reference values from other modules
Sref =  obj.Aircraft.Reference.Area;

%% Create the cases to be analyzed
% 1. Takeoff, 2. Landing and 3. Cruise    

% Take-off
cases{1}.FlightMode = 'Takeoff';
cases{1}.Atm   =  Atmosphere(0);
cases{1}.P     =  E.Power; %T/O power
cases{1}.alpha =  obj.Controller.getSetting('AoATakeOff');
cases{1}.CLmax =  Aero.CLmax.Takeoff;
%VStall         =  Aero.Velocity.VS.Takeoff;
cases{1}.Vinf  =  Aero.Velocity.VR.Takeoff;
cases{1}.qinf  =  0.5*cases{1}.Atm.Density*cases{1}.Vinf^2;
% Landing
cases{2}.FlightMode = 'Landing';
cases{2}.Atm   =  Atmosphere(0);
cases{2}.P     =  E.Power;%worst case => T/O power for balked landing?
cases{2}.alpha =  obj.Controller.getSetting('AoALanding');
cases{2}.CLmax =  Aero.CLmax.Landing;
%VStall         =  Aero.Velocity.VS.Landing;
cases{2}.Vinf  =  Aero.Velocity.VR.Landing; %rotate balked landing?
cases{2}.qinf  =  0.5*cases{2}.Atm.Density*cases{2}.Vinf^2;
% Cruise
cases{3}.FlightMode = 'Cruise';
cases{3}.Atm   =  Atmosphere(obj.Aircraft.Requirements.Altitude);
cases{3}.P     =  E.Power*obj.Controller.getSetting('maxcontpowersetting');
cases{3}.alpha =  obj.Controller.getSetting('AoACruise');
cases{3}.CLmax =  Aero.CLmax.Clean;
cases{3}.Vinf  =  obj.Aircraft.Requirements.CruiseSpeed;
cases{3}.qinf  =  0.5*cases{3}.Atm.Density*cases{3}.Vinf^2;

%% Determine slipstream velocity and contraction    
% Per case
for i = 1:length(cases)
    % Thrust and thrust coefficient 
    cases{i}.T   = cases{i}.P  / cases{i}.Vinf;
    cases{i}.CT  = cases{i}.T / (cases{i}.qinf * Sref);
    % Speeds and dynamic pressure update in the slipstream
    % Speed according to Bouquet&Vos Eq. 7
    cases{i}.DV  = cases{i}.Vinf * (sqrt(1+cases{i}.CT*(Sref/(E.FanDiameter^2*pi/4)))-1);
    cases{i}.VS  = cases{i}.Vinf+cases{i}.DV;
    cases{i}.qs  = 0.5*cases{i}.Atm.Density*cases{i}.VS^2;
    % Contraction of the slipstream diameter according to Bouquet&Vos Eq. 6
    if cases{i}.DV ~= 0
        cases{i}.DS  = E.FanDiameter*sqrt((cases{i}.Vinf+0.5*cases{i}.DV)/(cases{i}.Vinf+cases{i}.DV));
    else
        cases{i}.DS = 0;
    end
end
end
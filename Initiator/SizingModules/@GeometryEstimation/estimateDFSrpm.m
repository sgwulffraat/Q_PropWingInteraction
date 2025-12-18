function estimateDFSrpm(obj)
%% Function Description
%  This function is used to determine the ideal diameter of the ducted fan
%  system, and hence which requirement there is for the rpm. 

% Nick van den Dungen (2016)
% Modified by Maurice Hoogreef (2017)

%% Input
Mtip            = obj.Controller.getSetting('MaxPropTipMach');          % [-]       Fan tip Mach number
RPM0            = obj.Controller.getSetting('RPM');                     % [1/min]   Fan revolutions per minute
FanTC      = obj.Controller.getSetting('FanTipClearance');              % [m]       Fan tip clearance 
CruiseAltitude  = obj.Aircraft.Requirements.Altitude;                   % [m]       Cruising Altitude 
[~,a]           = atmosisa(CruiseAltitude);                             % [kg/m^3]  Air Density at cruise altitude 
M               = obj.Aircraft.Requirements.CruiseMach;                 % [-]       Cruise Mach Number
DuctTcratio     = obj.Controller.getSetting('NacelleTcRatio');

% Reference Data acquired from the ATR72-600
ShRef           = 9.1876;
CLaRef          = 5.0711;
EtaRef          = ShRef*CLaRef;

%% Loop 
i = 0;
j = 0;
Results = [];
for RPM = 1200:100:2200
    i = i+1;
    for AR = 0.3:0.25:10  
        j = j+1;
        
        % Assume ideal lift curve slop for a 2D duct airfoil
        Cla2D = 2*pi;
        
        % Determine CLa of a ring wing
        % Model by Weissinger, best model for ring wings, well validated
        % Based on thesis of Vikesh Harinarain (2016)
        lambda      = 1/AR;
        zeta_W      = 1/(1+lambda*(pi/2)+lambda*atan(1.2*lambda));
        CLaRW       = (pi/2)*zeta_W*Cla2D;
        
        % Geometrical properties
        FanDiameter     = sqrt(a^2/(pi^2*(RPM/60)^2)*(Mtip^2 - M^2));       % [m]       Fan diameter Maximum Propeller Tip Speed (Roskam)
        DuctChord       = FanDiameter/AR;                                   % [m]       Duct chord
        DuctThickness   = DuctChord* DuctTcratio;                           % [m]       Duct thickness
        DuctDiameter    = FanDiameter+FanTC;                       % [m]       Duct diameter
        SurfaceAreaProj = DuctDiameter*DuctChord;                           % [m^2]     Horizontal projected surface area
        
        % Performance Indicator
        Eta(i,j) = SurfaceAreaProj*CLaRW;
        
        Results = [Results; DuctDiameter AR Eta(i,j) RPM];
        
    end
end

%% Plot

figure;
hold on
plot3(Results(:,1), Results(:,2), Results(:,3), 'o')
plot3(Results(:,1), Results(:,2), ones(size(Results(:,1))).*EtaRef, 'o')
xlabel('D_{duct}(rpm) [m]')
ylabel('AR = C_{duct}/D_{fan} [-]')
zlabel('(C_{L_{\alpha, ring-wing}})(S_{h}) [1/rad*m^2]')
grid on


figure;
hold on
plot3(Results(:,4), Results(:,2), Results(:,3), 'o')
plot3(Results(:,4), Results(:,2), ones(size(Results(:,1))).*EtaRef, 'o')
xlabel('RPM [1/min]')
ylabel('AR = C_{duct}/D_{fan} [-]')
zlabel('(C_{L_{\alpha, ring-wing}})(S_{h}) [1/rad*m^2]')
grid on

end


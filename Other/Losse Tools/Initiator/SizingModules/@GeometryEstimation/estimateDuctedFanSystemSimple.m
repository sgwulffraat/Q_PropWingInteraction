function estimateDuctedFanSystemSimple(obj)
%% Function Description
%  This function is used to determine the ideal diameter of the ducted fan
%  system, and hence which requirement there is for the rpm. 

% Nick van den Dungen (2016)

%% Input
Mtip            = obj.Controller.getSetting('MaxPropTipMach');          % [-]       Fan tip Mach number
RPM0            = obj.Controller.getSetting('RPM');                     % [1/min]   Fan revolutions per minute
FanTC      = obj.Controller.getSetting('FanTipClearance');    % [-]       Fan tip clearance ratio
CruiseAltitude  = obj.Aircraft.Requirements.Altitude;                   % [m]       Cruising Altitude 
[~,a]           = atmosisa(CruiseAltitude);                             % [kg/m^3]  Air Density at cruise altitude 
M               = obj.Aircraft.Requirements.CruiseMach;                 % [-]       Cruise Mach Number
DuctTcratio     = obj.Controller.getSetting('NacelleTcRatio');           % [-]       Thickness to chord ratio of the duct airfoil
CLaDFSfactor    = obj.Controller.getSetting('CLaDFSfactorDesign');      % [-]       Design correction factor for the CLa of a ring-wing, to get the CLa of a ducted fan

% Reference Data acquired from the ATR72-600
ShRef           = 9.1876;
CLaRef          = 5.0711;
EtaRef          = ShRef*CLaRef;
HTeffRef        = obj.Controller.getSetting('HorizontalTailEffectiveness');

%% Loop 
Results             = [];
Compliance          = [];

% Ranges of Aspect Ratio
ARmin = obj.Controller.getSetting('NacelleAspectRatioMin');
ARmax = obj.Controller.getSetting('NacelleAspectRatioMax');

ARrange             = ARmin:0.01:ARmax;
RPMrange            = 1200:50:2200;
for i = 1:length(RPMrange)
    RPM = RPMrange(i);    
    for j = 1:length(ARrange)
        AR = ARrange(j);       
        % Assume ideal lift curve slop for a 2D duct airfoil
        Cla2D = 2*pi;
        
        % Determine CLa of a ring wing
        % Model by Weissinger, best model for ring wings, well validated
        % Bas3ed on thesis of Vikesh Harinarain (2016)
        lambda      = 1/AR;
        zeta_W      = 1/(1+lambda*(pi/2)+lambda*atan(1.2*lambda));
        CLaRW       = (pi/2)*zeta_W*Cla2D;
        CLaDFS      = CLaRW*CLaDFSfactor;
        
        % Geometrical properties
        FanDiameter     = sqrt(a^2/(pi^2*(RPM/60)^2)*(Mtip^2 - M^2));       % [m]       Fan diameter Maximum Propeller Tip Speed (Roskam)
        DuctChord       = FanDiameter/AR;                                   % [m]       Duct chord
        DuctThickness   = DuctChord* DuctTcratio;                           % [m]       Duct thickness
        DuctDiameter    = FanDiameter*+FanTC;                       % [m]       Duct diameter
        SurfaceAreaProj = DuctDiameter*DuctChord;                           % [m^2]     Horizontal projected surface area
        DuctVolume      = pi*(DuctDiameter/2)*DuctChord;                    % [m^3]     Reference volume of the duct
        DuctDiameterRange(j) = DuctDiameter;
        
        % Performance Indicator
        Eta(i,j) = SurfaceAreaProj*CLaDFS;
        
        % Store results
        Results = [Results; DuctDiameter AR Eta(i,j) RPM DuctVolume];
        
        % Check results for compliance
        if Eta(i,j)>= EtaRef
            Compliance = [Compliance; DuctDiameter AR Eta(i,j) RPM DuctVolume];
        end               
    end
   
    % Interpolate AR such that it exactly matches EtaRef
    ARi(i)              = interp1(Eta(i,:), ARrange, EtaRef);
    DuctDiameteri(i)    = DuctDiameter;
end

%% Select Ideal AR and RPM Combination
EtaMin  = min(Compliance(:,3));                 
RowNr   = find(Compliance(:,3) == EtaMin);
VolumeMin = min(Compliance(:,5));
RowNr   = find(Compliance(:,5) == VolumeMin);
ARdes   = Compliance(RowNr,2);
RPMdes  = Compliance(RowNr, 4);

% Update Settings
obj.Controller.Settings.nacelleaspectratio  = ARdes;
obj.Controller.Settings.rpm                 = RPMdes;

% Estimate Engines
obj.estimateEngines;
obj.positionEngines;
obj.estimatePylons;

% Check HorizontalTailEffectiveness
HTeffData = GeometryEstimation.getHTailEffectiveness(obj, 'Design');

disp(['RPM = ', num2str(RPMdes), ' ,AR = ', num2str(ARdes), ' , HTeff = ', num2str(HTeffData.HTailEffectiveness)]);

%% Plot

figARvsDduct = obj.Controller.getFigure(80);
clf(figARvsDduct);
set(figARvsDduct,'name','Duct AspectRatio vs Diameter')
hold on
plot3(Results(:,1), Results(:,2), Results(:,3), '.')
plot3(Results(:,1), Results(:,2), ones(size(Results(:,1))).*EtaRef, '.')
xlabel('D_{duct}(rpm) [m]')
ylabel('AR = C_{duct}/D_{fan} [-]')
zlabel('(C_{L_{\alpha, DFS}})(S_{h}) [1/rad*m^2]')
grid on

figARvsRPM = obj.Controller.getFigure(81);
clf(figARvsRPM);
set(figARvsRPM,'name','Duct AspectRatio vs RPM')
hold on
plot3(Results(:,4), Results(:,2), Results(:,3), '.')
plot3(Results(:,4), Results(:,2), ones(size(Results(:,1))).*EtaRef, '.')
xlabel('RPM [1/min]')
ylabel('AR = C_{duct}/D_{fan} [-]')
zlabel('(C_{L_{\alpha, DFS}})(S_{h}) [1/rad*m^2]')
grid on

figARvsRPMforEtaRef = obj.Controller.getFigure(82);
clf(figARvsRPMforEtaRef);
set(figARvsRPMforEtaRef,'name','Duct AspectRatio vs RPM for \eta_{ref}')
hold on
plot(ARi, DuctDiameteri, '.-', 'DisplayName', strcat(['Deisgn curve for \eta = S_h*C_{L_{\alpha}} = ', num2str(EtaRef)]));
xlabel('AR = C_{duct}/D_{fan} [-]')
ylabel('RPM [1/min]')
legend(gca,'show','Location','Best')
grid on

figARvsDductforEtaRef = obj.Controller.getFigure(83);
clf(figARvsDductforEtaRef);
set(figARvsDductforEtaRef,'name','Duct AspectRatio vs Diameter for \eta_{ref}')
hold on
plot(ARi, DuctDiameteri, '.-', 'DisplayName', strcat(['Deisgn curve for \eta = S_h*C_{L_{\alpha}} = ', num2str(EtaRef)]));
xlabel('AR = C_{duct}/D_{fan} [-]')
ylabel('D_{duct}(rpm) [m]')
legend(gca,'show','Location','Best')
grid on

end


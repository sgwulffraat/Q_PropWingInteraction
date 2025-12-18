function estimateDuctedFanSystemManual(obj)
%% Function Description
% This function is used to manually size the ducted fan system. The
% aspectratio and rpm are retrieved from the settings file. 

% Nick van den Dungen (2016)

%% Input

disp('Run: DFS optimization...')
tic

% Ranges of the design parameters
ARmin = obj.Controller.getSetting('NacelleAspectRatioMin');
ARmax = obj.Controller.getSetting('NacelleAspectRatioMax');
ARrange     = [ARmin ARmax];
RPMrange    = [1200 2000];

% Paramater which is varied: AR or rpm
LoopVar = 'AR';

% Switch name ar to nacelleaspectratio (typing this each time takes too
% long...)
if strcmp(LoopVar, 'AR')
    LoopVar = 'nacelleaspectratio';
end

% Some other Settings
dAR     = 0.1;                                             % [-]       Step size for aspect ratio
dRPM    = 100;                                              % [1/min]   Step size for rpm
AR      = min(ARrange):dAR:max(ARrange);                    % [-]       AR design vector
RPM     = min(RPMrange):dRPM:max(RPMrange);                 % [1/min]   RPM design vector
HTeff   = [];                                               % [-]       Empty HorizontalTailEffectiveness vector
HTeffRef = obj.Controller.Settings.htaileffectiveness;      % [-]       Reference HorizontalTailEffectiveness
FlightMode = 'Design';

FligthConditions.FlightMode = FlightMode;

%% Determine Design Parameter

if strcmp(LoopVar, 'rpm')
    Par = RPM;
    AR = obj.Controller.Settings.nacelleaspectratio;
elseif strcmp(LoopVar, 'nacelleaspectratio')
    Par = AR;
    RPM = obj.Controller.Settings.rpm;
end

%% Check
    
for i = 1:length(Par)
    ParSelect(i) = Par(i);
    if strcmp(LoopVar, 'nacelleaspectratio')
        obj.Controller.Settings.nacelleaspectratio = Par(i);
        ARi = Par(i);
        RPMi = RPM;
    elseif strcmp(LoopVar,'rpm')
        obj.Controller.Settings.rpm = Par(i);
        RPMi = Par(i);
        ARi = AR;
    end

    % Estimate Engines
    disp(['DFS sizing for [AR , RPM] = [', num2str(ARi), ' , ', num2str(RPMi), '] ...']);
    obj.estimateEngines;
    obj.positionEngines;
    obj.estimatePylons;
    % Determine current horizontal tail effectiveness
    HTeffData = GeometryEstimation.getHTailEffectiveness(obj, FligthConditions, []);
    HTeff(i) = HTeffData.HTailEffectiveness;
    
    % Check if configuration with lowest AR or RPM can comply with HTeffRef
    % NOTE that the lowest AR and RPM result in max HTeff
    if Par(i)==min(Par) && HTeff(i)<HTeffRef
        disp(['HorizontalTailEffectiveness requirement cannot be met, take min ', num2str(LoopVar)]);
        ResFlag = false;
        break
    else
        ResFlag = true;
    end        
    
%     if HTeff(i)<HTeffRef
%         break
%     end
    
end

%% Plot
if ResFlag == true
    figAR = obj.Controller.getFigure(299);
    clf(figAR);
    set(figAR,'name','Duct AR vs HTailEffectiveness')
    hold on
    plot(ParSelect, HTeff, '.-');
    plot([min(ParSelect) max(ParSelect)], [HTeffRef HTeffRef], 'k--'); 
    % title(strcat(['Duct AR vs \eta_{HT}, RPM = ', num2str(RPM)]));
    % xlabel('Duct Aspect Ratio, D_{prop}/L_{duct} [m]')
    xlabel(num2str(LoopVar));
    ylabel('\eta_{HT} =(S_{ht}/S_{w}) (L_{ht}/MAC) C_{L_{\alpha}} [-]')
end

if ResFlag == true
    figAR = obj.Controller.getFigure(298);
    clf(figAR);
    set(figAR,'name','Duct AR vs HTailEffectiveness')
    hold on
    plot(ParSelect, 1./HTeff, '.-');
    plot([min(ParSelect) max(ParSelect)], 1./[HTeffRef HTeffRef], 'k--'); 
    % title(strcat(['Duct AR vs \eta_{HT}, RPM = ', num2str(RPM)]));
    % xlabel('Duct Aspect Ratio, D_{prop}/L_{duct} [m]')
    xlabel(strcat([num2str(LoopVar)]));
    ylabel('(\eta_{HT})^{-1}')
end

%% Interpolate AR to find ARopt
if ResFlag == true
    ParOpt = interp1(HTeff, ParSelect, HTeffRef);
    ParOptRounded = round(ParOpt, 2);
    if strcmp(LoopVar, 'rpm')
        RPMopt  = ParOptRounded;
        ARopt   = ARi;
    else
        RPMopt  = RPMi;
        ARopt   = ParOptRounded;
    end
    disp(['-> Optimum : AR = ', num2str(ARopt), ' , RPM = ', num2str(RPMopt), ' , HTeff = ', num2str(HTeffRef)])
else
    % Although min(Par) will not meet the HTeff requirement, it is
    % required to find a value to continue with the rest of the Initiator
    ParOptRounded = min(Par);
end

%% Final Values
% Get optimum aspect ratio
obj.Controller.Settings.(LoopVar) = ParOptRounded;
% Estimate Engines
obj.estimateEngines;
obj.positionEngines;
obj.estimatePylons;
% Determine current horizontal tail effectiveness
[HTeffData] = GeometryEstimation.getHTailEffectiveness(obj, FligthConditions, []);
disp([num2str(LoopVar), ' = ', num2str(ParOptRounded)]);


end


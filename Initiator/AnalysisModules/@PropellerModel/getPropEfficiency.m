function [PropEfficiency] = getPropEfficiency(obj, Airspeed, Thrust, Altitude)
%% Function Description
% This function determines the propeller efficiency of ducted and unducted
% propellers, based on the free stream conditions

% Nick van den Dungen (2016)

%% Inputs
% Airspeed [m/s]
Engine      = obj.Aircraft.Parts.Engine1;           % Engine object (just take the 1st one for simplicity)
Propeller   = Engine.Fan;                           % Propeller object
FanDiameter = Propeller.Diameter;                   % Fan diameter                  [m]
RPM         = obj.Controller.Settings.rpm;          % Fan revolutions per minute    [1/min]
PropName    = Engine.Fan.Name;                      % Name of the propeller
 
%% Advance Ratio 
[AdvanceRatio] = PropellerModel.getAdvanceRatio(FanDiameter, RPM, Airspeed);

%% Determine PropEfficiency Method

% Check if MaxEffResuls.dat exist
if exist(strcat(['Data/PropellerDB/', num2str(PropName), '/MaxEffResults.dat'])) ~=0
    PropMapFlag = true;
else
    PropMapFlag = false;
end

%% PropellerMap Method
% Interpolate the PropEfficiency based on the free stream condition and the
% propeller map look-up table.

if PropMapFlag == true
    
    % Check if PropellerMap already exists
    if isempty(obj.Controller.AnalysisModules.PropellerModel.PropellerMap)
    
        % Load MaxEffResults.dat
        Data = importdata(strcat(['Data/PropellerDB/', num2str(PropName), '/MaxEffResults.dat']), 'r');
        nLines = size(Data,1);

        % Extract data from the .dat file
        j = 0;
        for i = 1:nLines
            % Check if line is comment or not. Commented lines have % in the front
            if isempty(strfind(Data{i}, '%'))
                j = j+1;
                a =  textscan(Data{i},'%f %f %f %f %f','delimiter',' ');
                J(j)           = a{1};  % Advance Ratio         [-]
                EffMax(j)      = a{2};  % Max efficiency        [-]
                Beta075(j)     = a{3};  % Blade pitch           [-]
                CT(j)          = a{4};  % Thrust coefficient    [-]
                CP(j)          = a{5};  % Power coefficient     [-]
            end
        end

        % Store data in PropellerMap struct
        PropellerMap.PropName   = PropName;
        PropellerMap.J          = J;
        PropellerMap.EffMax     = EffMax;
        PropellerMap.Beta075    = Beta075;
        PropellerMap.CT         = CT;
        PropellerMap.CP         = CP;

        % Store data in PropellerModel
        obj.Controller.AnalysisModules.PropellerModel.PropellerMap = PropellerMap;
        
    else
        % Load PropellerMap
        PropellerMap = obj.Controller.AnalysisModules.PropellerModel.PropellerMap;
        
    end
    
    % Check if AdvanceRatio lies within the propellermap
    if AdvanceRatio > max(PropellerMap.J) || AdvanceRatio < max(PropellerMap.J)
        % Use extrapolation to get the PropEfficiency
        PropEfficiency = interp1(PropellerMap.J, PropellerMap.EffMax, AdvanceRatio);
        % Check if interpolation makes sense
        if AdvanceRatio > max(PropellerMap.J) && PropEfficiency < max(PropellerMap.EffMax) ||...
                AdvanceRatio < max(PropellerMap.J) && PropEfficiency < 0 || isnan(PropEfficiency)
            warning('PropellerMap nterpolation is does not result in feasible PropEfficiency. ActuatorDiskTheory is used instead.');
            PropMapFlag = false;
        end   
    else
        PropMapFlag = false;
        warning('Current AdvanceRatio lies outside range of the PropellerMap. ActuatorDiskTheory is used instead.');
    end

   
end

%% Actuator Disc Theory
% Determine the ideal propeller efficiency based on the Actuator Disk
% Theory (ADT)
if PropMapFlag == false
    Correction  = 0.9;                  % Correction factor to scale down the ideal ADT solution    [-]
    Aprop       = Propeller.FanArea;    % Determine effective propeller frontal area                [m^2]
    [~,~,~,rho] = atmosisa(Altitude);   % Air density                                               [kg/m^3]
    
    % Check Airspeed for static thrust
    if Airspeed == 0
        Airspeed = 1;
    end
    
    % Get PropEfficiency
    PropEfficiency = (2/(1+((Thrust/(Aprop * Airspeed^2 * rho/2))+1)^0.5))*Correction;
end

 end % End of getPropEfficiency.m


function [Results] = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission)
% This function simulates a mission

% % Inputs:
% OEM = Operating Empty Mass [kg]
% PM = Payload Mass [kg]
% FM = Fuel Mass, Fuel mode requires an estimate to be more accurate [kg]
% range = total range of the mission, can be 0 for Range mode[km]
% mode = Range (to determine range for an input fuel) or Fuel (to determine fuel for an input range)
% extendedmission = 0 for none, 1 to include a diversion in the mission calculations

Inputs.FM = FM;
Inputs.CruiseAltitude = Altitude;
Inputs.CruiseMach = Mach;

Engine = obj.Aircraft.findPart('Engine');
Inputs.engineType  = Engine{1}.Type;

if strcmp(Inputs.engineType, 'TurboProp')
    Inputs.PropDiameter = Engine{1}.Fan.Diameter;
end

%% Get data from other modules
% Wave drag estimation not used because of bugs

loiterAltitude = ft2m(obj.Controller.getSetting('AltitudeLoiter'));
cruiseScenario  = obj.Controller.getSetting('MissionCruiseScenario');
climbInterval = ft2m(obj.Controller.getSetting('MissionStepClimbSize')); % Default 2000ft

ATMSeaLevel = Atmosphere(0);
g = ATMSeaLevel.Gravity;

% Reserve fuel fraction
if isfield(obj.Aircraft.Requirements,'LoiterTime')
    loiterTime  = obj.Aircraft.Requirements.LoiterTime*60;
else
    loiterTime = 30*60; % sec
end
% Diversion range
if isfield(obj.Aircraft.Requirements,'DivRange')
    alternateRange  = obj.Aircraft.Requirements.DivRange;
else
    alternateRange = 500; % km
end
% % Extension time
% if isfield(obj.Aircraft.Requirements,'ExtensionTime')
%     extensionTime = obj.Aircraft.Requirements.ExtensionTime;
% else
%     extensionTime = 0; % sec
% end
%
% % Reserve fuel fraction
% if isfield(obj.Aircraft.Requirements,'resFuelFrac')
%     fractionReserveFuel = obj.Aircraft.Requirements.resFuelFrac;
% else
%     fractionReserveFuel = 0;
% end

if obj.Controller.getSetting('MissionDiversionAltitude') ~= 0
    alternateAltitude = obj.Controller.getSetting('MissionDiversionAltitude');  % m
else
    alternateAltitude = Altitude; % m
end

%% Calculate Rotation and V2 speed with One Engine Inoperative
TOM = ZFM + FM;
Inputs.TOM = TOM;
[VR,V2]= rotationspeed(obj,Inputs);


%% Start Mission
clear S
S.count(1) = 1;
S.t(1) = 0;
S.V(1) = 0;
S.h(1) = 0;
S.R(1) = 0;
S.W(1) = TOM*g;
S.Wfb(1) = 0;
S.gamma(1) = 0;
S.theta(1) = 0;
S.CO2eqCO2(1) = 0;
S.CO2eqH2O(1) = 0;
S.CO2eqNOx(1) = 0;
S.fakefuel(1) = 0;
Vef = inf;
Abort = 0;

switch Inputs.engineType
    case 'TurboFan'
        if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
            Engines = obj.Aircraft.findPart('Engine');
            %dirty fix for hybrid method running conventional aircraft only.
            Ttakeoff = Engines{1}.Thrust*length(Engines);
        else
            Ttakeoff = Inputs.WTloadingResults.TotalStaticThrust;
        end
        S.T(1) = Ttakeoff;
end

switch Inputs.engineType
    case 'TurboFan'
        % Take-off
        [Rto,S] = takeoff(obj,Inputs,S,VR,Vef,Abort);
        Results.Thrust.Takeoff = max(S.T);
        % Climb
        [Rcl,S] = climb(obj,Inputs,S,Altitude,V2,cruiseScenario);
        idx = length(S.T);
        % Cruise
        % Determine mission fuel mass (only used for missions which cruise based on an available fuel not range required)
        FMmission = (ZFM+FM)*Inputs.FFMission;
        [Rcr,S] = cruise(obj,Inputs,S,Range,FMmission,cruiseScenario,climbInterval,mode,Inputs.FFMission);
        Results.Thrust.CruiseStart = S.T(idx+1);
        % Descent
        [Rd,S] = descent(obj,Inputs,S,15);
    case {'TurboProp', 'DuctedFan'}
        % Take-off
        [Rto,S] = takeoffprop(obj,Inputs,S,VR,Vef,Abort);
        Results.Thrust.Takeoff = max(S.T);
        % Climb
        [Rcl,S] = climbprop(obj,Inputs,S,Altitude,V2,cruiseScenario);
        idx = length(S.T);
        % Cruise
        % Determine mission fuel mass (only used for missions which cruise based on an available fuel not range required)
        FMmission = (ZFM+FM)*Inputs.FFMission;
        [Rcr,S] = cruiseprop(obj,Inputs,S,Range,FMmission,cruiseScenario,climbInterval,mode,Inputs.FFMission);
        Results.Thrust.CruiseStart = S.T(idx+1);
        % Descent
        [Rd,S] = descentprop(obj,Inputs,S,15);
end

% Extended mission
if ExtendedMission == 1
    
    fprintf('Running Extended mission...\n')
    
    % Alternate airport
    Ralternate = Rd.R(end)/1000+alternateRange;
    S.theta(Rd.count) = 2.5*pi/180; % Pitch during approach
    S.count = S.count - 1; % Start alternate climb one count before the descent ends
    
    switch Inputs.engineType
        case 'TurboFan'
            % Alternate climb
            [Raltcl,S] = climb(obj,Inputs,S,alternateAltitude,V2,1);
            % Alternate cruise
            AltcruiseScenario = 1;
            AltMode = 'Range';
            [Raltcr,S] = cruise(obj,Inputs,S,Ralternate,0,AltcruiseScenario,climbInterval,AltMode,Inputs.FFReserve);
            % Alternate descent 1
            [Raltd,S] = descent(obj,Inputs,S,loiterAltitude);
            % Alternate hold/loiter
            [Ralthold,S] = hold(obj,Inputs,S,loiterTime);
            % Alternate descent 2
            [Raltd2,S] = descent(obj,Inputs,S,15);
        case {'TurboProp', 'DuctedFan'}
            % Alternate climb
            [Raltcl,S] = climbprop(obj,Inputs,S,alternateAltitude,V2,1);
            % Alternate cruise
            AltcruiseScenario = 1;
            AltMode = 'Range';
            [Raltcr,S] = cruiseprop(obj,Inputs,S,Ralternate,0,AltcruiseScenario,climbInterval,AltMode,Inputs.FFReserve);
            % Alternate descent 1
            [Raltd,S] = descentprop(obj,Inputs,S,loiterAltitude);
            % Alternate hold/loiter
            [Ralthold,S] = holdprop(obj,Inputs,S,loiterTime);
            % Alternate descent 2
            [Raltd2,S] = descentprop(obj,Inputs,S,15);
    end
    
    % Reserve fuel
    %         Wfbreserve = fractionReserveFuel*Rl.Wfb;
    %
    %         Raltrest = (Raltd.R-Raltcr.R)+(Raltl.R-Raltd2.R); % Set length of descent+landing+extended mission to feed back to cruise inputs
    %         Wfbrest = Raltl.Wfb-Rcr.Wfb;  % Set length of descent+landing+extended mission to feed back to cruise inputs
    %
    %         if strcmp(mode,'Range') == 1 % Calculate expended fuel mass + reserves
    %             FuelMass = (Raltl.Wfb+Wfbreserve+Wfbextension)/g;
    %         end
end

% Landing
switch Inputs.engineType
    case 'TurboFan'
        [Rl,S] = landing(obj,Inputs,S);
    case {'TurboProp', 'DuctedFan'}
        [Rl,S] = landingprop(obj,Inputs,S);
end

%% Plot results
obj.plotMission(S,Inputs);
switch Inputs.engineType
    case 'TurboFan'
%         obj.number=obj.number+1;
        
%         figure(500+obj.number)
%         plot(S.t(2:end)./60,S.T(2:end)/1000,'g')
%         %        hold on
%         %        plot(S.t(2:end)./60,S.Tavail1(2:end)/1000,'b--')
%         %        plot(S.t(2:end)./60,S.Tavail2(2:end)/1000,'r--')
%         xlabel('Time [min]')
%         ylabel('T [kN]')
end
%% Results

if ExtendedMission == 1
    Results.Range.Standard = Rd.R/1000; % in km
    
    TotalFuelBurn = Rl.Wfb/g;
    TOMnew = ZFM+TotalFuelBurn;
    
    Results.FuelBurn.Standard.Takeoff = Rto.Wfb;
    Results.FuelBurn.Standard.Climb = (Rcl.Wfb-Rto.Wfb)/g;
    Results.FuelBurn.Standard.Cruise = (Rcr.Wfb-Rcl.Wfb)/g;
    Results.FuelBurn.Standard.Descent = (Rd.Wfb-Rcr.Wfb)/g;
    Results.FuelBurn.Extended.Climb = (Raltcl.Wfb-Rd.Wfb)/g;
    Results.FuelBurn.Extended.Cruise = (Raltcr.Wfb-Raltcl.Wfb)/g;
    Results.FuelBurn.Extended.Descent = ((Raltd.Wfb-Raltcr.Wfb)+(Raltd2.Wfb-Ralthold.Wfb))/g;
    Results.FuelBurn.Extended.Hold = (Ralthold.Wfb-Raltd.Wfb)/g;
    Results.FuelBurn.Extended.Landing = (Rl.Wfb-Raltd2.Wfb)/g;
    Results.FuelBurn.Extended.ReserveFuel = (Rl.Wfb-Rd.Wfb)/g;
    Results.FuelBurn.Standard.Mission = Rd.Wfb/g;
    Results.FuelBurn.Total = TotalFuelBurn;
    
    Results.FuelFractions.Standard.Takeoff = Rto.Wfb/(TOMnew*g);
    Results.FuelFractions.Standard.Climb = (Rcl.Wfb-Rto.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Cruise = (Rcr.Wfb-Rcl.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Descent = (Rd.Wfb-Rcr.Wfb)/(TOMnew*g);
    Results.FuelFractions.Extended.Climb = (Raltcl.Wfb-Rd.Wfb)/(TOMnew*g);
    Results.FuelFractions.Extended.Cruise = (Raltcr.Wfb-Raltcl.Wfb)/(TOMnew*g);
    Results.FuelFractions.Extended.Descent = ((Raltd.Wfb-Raltcr.Wfb)+(Raltd2.Wfb-Ralthold.Wfb))/(TOMnew*g);
    Results.FuelFractions.Extended.Hold = (Ralthold.Wfb-Raltd.Wfb)/(TOMnew*g);
    Results.FuelFractions.Extended.Landing = (Rl.Wfb-Raltd2.Wfb)/(TOMnew*g);
    Results.FuelFractions.Extended.ReserveFuel = (Rl.Wfb-Rd.Wfb)/(ZFM*g);
    Results.FuelFractions.Standard.Mission = Rd.Wfb/(TOMnew*g);
    Results.FuelFractions.Total = TotalFuelBurn/TOMnew;
    
    %in kg CO2 equivalent emissions
    Results.Emissions.Standard.CO2 = Rd.CO2eqCO2;
    Results.Emissions.Standard.H2O = Rd.CO2eqH2O;
    Results.Emissions.Standard.NOx = Rd.CO2eqNOx;
    Results.Emissions.Standard.Total = Rd.CO2eqCO2+Rl.CO2eqH2O+Rl.CO2eqNOx;
    
    Results.Emissions.Extended.CO2 = Rl.CO2eqCO2;
    Results.Emissions.Extended.H2O = Rl.CO2eqH2O;
    Results.Emissions.Extended.NOx = Rl.CO2eqNOx;
    Results.Emissions.Extended.Total = Rl.CO2eqCO2+Rl.CO2eqH2O+Rl.CO2eqNOx;
    
else
    Results.Range.Standard = Rl.R/1000; % in km
    
    TotalFuelBurn = Rl.Wfb/g;
    TOMnew = ZFM+TotalFuelBurn;
    
    Results.FuelBurn.Standard.Takeoff = Rto.Wfb;
    Results.FuelBurn.Standard.Climb = (Rcl.Wfb-Rto.Wfb)/g;
    Results.FuelBurn.Standard.Cruise = (Rcr.Wfb-Rcl.Wfb)/g;
    Results.FuelBurn.Standard.Descent = (Rd.Wfb-Rcr.Wfb)/g;
    Results.FuelBurn.Standard.Landing = (Rl.Wfb-Rd.Wfb)/g;
    Results.FuelBurn.Standard.Mission = Rl.Wfb/g;
    Results.FuelBurn.Total = TotalFuelBurn;
    
    Results.FuelFractions.Standard.Takeoff = Rto.Wfb/(TOMnew*g);
    Results.FuelFractions.Standard.Climb = (Rcl.Wfb-Rto.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Cruise = (Rcr.Wfb-Rcl.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Descent = (Rd.Wfb-Rcr.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Landing = (Rl.Wfb-Rd.Wfb)/(TOMnew*g);
    Results.FuelFractions.Standard.Mission = Rl.Wfb/(TOMnew*g);
    Results.FuelFractions.Total = TotalFuelBurn/TOMnew;
    
    % in kg CO2 equivalent emissions
    Results.Emissions.Standard.CO2 = Rl.CO2eqCO2;
    Results.Emissions.Standard.H2O = Rl.CO2eqH2O;
    Results.Emissions.Standard.NOx = Rl.CO2eqNOx;
    Results.Emissions.Standard.Total = Rl.CO2eqCO2+Rl.CO2eqH2O+Rl.CO2eqNOx;
    
end

end

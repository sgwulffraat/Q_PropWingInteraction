function estimateEngines(obj)
%ESTIMATEENGINES Estimates engine parameters

Engines = obj.Aircraft.findPart('Engine');
noEngines = length(Engines);

AtmTO = Atmosphere(0);
AtmCr = Atmosphere(obj.Aircraft.Requirements.Altitude);
Mach = obj.Aircraft.Requirements.CruiseMach;

if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    WTL_results = obj.Controller.getModuleResults('Class1Hybrid');
    if ~isfield(WTL_results,'WS')
        %hybrid config but not hybrid controller!
        WTL_results = obj.Controller.getModuleResults('WingThrustLoading');      
    end
else
    WTL_results = obj.Controller.getModuleResults('WingThrustLoading');
end
if isfield(WTL_results,'TW')
    % Thrust loading is defined at sea-level (TO conditions)
    Tgt = obj.WeightResults.HarmonicMission.MTOM * AtmTO.Gravity * WTL_results.TW;    
    Pgt = 0;
    Pem = 0;
    Pgen = 0;
elseif isfield(WTL_results,'ComponentWP')
    Pgt = WTL_results.HarmonicMission.MTOM * AtmTO.Gravity / WTL_results.ComponentWP.GT;
    TW_WSdes = WTL_results.HEPDesign.TW_WSdes.minWS;

    WPdes = WTL_results.HEPDesign.WPdes;
    m = WTL_results.HEPDesign.inputs.m;
    missionInpHEP = WTL_results.HEPDesign.inputs.m;
    
    WPgtpath = WPdes.minWS.gt;
    WPgbpath = WPdes.minWS.gb;
    
    if ~isnan(WPgbpath) && ~isnan(WPgtpath)
        powerRatio = ((1/WPgtpath)/((1/WPgtpath)+(1/WPgbpath)));
    elseif ~isnan(WPgtpath)
        powerRatio = 1;
    else %%full electric
        powerRatio = 0;
    end
    
    names = fieldnames(TW_WSdes);
    %correct wingloading for throttle setting, already corrected to MTOM
    %correct for delivered thrust by TF (depending on architecture, can
    %vary!; e.g. some part produced by electro motor)
    %correct for thrust lapse
    for idx = 1:length(names)
        throttleCorrected = TW_WSdes.(names{idx})/missionInpHEP.(names{idx}).xi;
        %NB this correction does not work for harvesting on primary
        thrustCorrected = throttleCorrected*powerRatio;
        mach = WTL_results.HEPDesign.AEROdes.minWS.(names{idx}).M;
        T.(names{idx}) = WTL_results.HarmonicMission.MTOM*AtmTO.Gravity*thrustCorrected/ obj.Aircraft.PerformanceParameters.ThrustAltMach(m.(names{idx}).h,mach);
    end
    
    %find the maximum thrust to find maximum installed thrust (in static
    %condition)
    Tgt = max(struct2array(T));
    
    Pem = WTL_results.HarmonicMission.MTOM * AtmTO.Gravity / WTL_results.ComponentWP.EM2;
    Pgen = WTL_results.HarmonicMission.MTOM * AtmTO.Gravity / WTL_results.ComponentWP.EM1;
    if isnan(Pem) && ~isnan(Pgen)
        Pem = Pgen;
    end
    
else
    Pgt = obj.WeightResults.HarmonicMission.MTOM * AtmTO.Gravity / WTL_results.WP;
    Tgt = 0;
    Pem = 0;
    Pgen = 0;
end

% find all engine motor components
turbines = cell(1,noEngines);
electrics = cell(1,noEngines);
generators = cell(1,noEngines);
for e = 1:noEngines
    turbines{e} = double(arrayfun(@(p) strcmp(p.Type,'Turbine'),Engines{e}.Motor));
    electrics{e} = double(arrayfun(@(p) strcmp(p.Type,'Electric'),Engines{e}.Motor));
    generators{e} = double(arrayfun(@(p) strcmp(p.Type,'Generator'),Engines{e}.Motor));
end

% find total number of turbines, electric motors and generators
noTurb = sum(cell2mat(turbines));
noElec = sum(cell2mat(electrics));
noGen = sum(cell2mat(generators));

% uniformly distribute input turbine, electric motor and generator power (all motors of same type equal)
Pturb = Pgt/noTurb;
Tturb = Tgt/noTurb;
if isfield(obj.ModuleInput,'EnginePowerSplit')
    EngineSplit = obj.ModuleInput.EnginePowerSplit;
    Pelec = Pem*EngineSplit;
else
    Pelec = Pem/noElec*ones(1,noEngines);
end
Pgen = Pgen/noGen;

if any(isnan(Pelec)) || any(isinf(Pelec)); Pelec = zeros(1,noEngines); end
if isnan(Pgen) || isinf(Pgen); Pgen = 0; end

turbinePower = cell(1,noEngines);
electricPower = cell(1,noEngines);
generatorPower = cell(1,noEngines);
motorPowers = cell(1,noEngines);
for e = 1:noEngines
    turbineThrust{e} = turbines{e}.*Tturb;
    turbinePower{e} = turbines{e}.*Pturb;
    electricPower{e} = electrics{e}*Pelec(e);
    generatorPower{e} = generators{e}.*Pgen;
    % concatenate all cells to one motor power architecture 
    motorPowers{e} = turbinePower{e} + electricPower{e} + generatorPower{e};
end
   
    
% noExtract = double(cellfun(@(p) ~isempty([strfind(p.Type,'Fan'),strfind(p.Type,'Prop')]),Engines));
% noAddition = double(cellfun(@(p) ~isempty(strfind(p.Type,'Gen')),Engines));
% splitExtract = zeros(1,length(noExtract));
% splitAddition = zeros(1,length(noAddition));
% if any(noExtract); splitExtract = noExtract./sum(noExtract); end;
% if any(noAddition); splitAddition = noAddition./sum(noAddition); end;
% EngineSplit = splitExtract + splitAddition;


%% Size each engine individually
for i = 1:noEngines
    E = Engines{i};
    
%     Power = Preq * EngineSplit(i);
%     Thrust = Treq * EngineSplit(i);
        
    % Size any ducts and the propulsors
    if E.Ducted && any(turbines{i}) && ~isempty(E.Fan) && strcmp(E.Fan.Type,'Fan')
        % TurboFan or BoostedTurboFan exception - duct sized first by thrust
        ThrustTurb =  turbineThrust{i}(turbineThrust{i}>0);
        if any(electrics{i})
            % BoostedTurbofan - thrust derived from respective motor powers
            ThrustElec = electricPower{e}(electricPower{e}>0) * obj.Aircraft.PerformanceParameters.Eta.P_GT.CR / obj.Aircraft.Requirements.CruiseSpeed;
            ThrustTotal = ThrustTurb + ThrustElec;
            E.Motor(turbines{i}>0).Thrust = ThrustTurb;
            E.Motor(electrics{i}>0).Thrust = ThrustElec;
            E.Thrust = ThrustTotal;
        else
            % Conventional turboFan - thrust is only thrust generated by turbine
            ThrustTotal = ThrustTurb;
            E.Thrust = ThrustTotal;
        end
        makeCB = sizeDuct(obj,E,ThrustTotal);
    end
    for j=1:length(E.Fan)
        Fan = E.Fan(j);
        [Fan.RadialPositions, ...
         Fan.ChordDistribution, ...
         Fan.PitchDistribution] = Fan.getFanGeometry(Fan);
     
        switch Fan.Type
            case 'Fan'
%                 E.Thrust = Thrust;
                sizeFan(obj,E,Fan);
            case 'Propeller'
                sizeProp(obj,Fan,AtmCr);
            otherwise
                error('Unsupported propulsor type!')
        end
    end
    if E.Ducted && ~exist('ThrustTotal','var')
        % Size by fan diameter
        ThrustTotal = [];
        makeCB = sizeDuct(obj,E,ThrustTotal);
        clear ThrustTotal
    end
    
    % Compute offset Fan wrt Nacelle
    if ~E.Ducted
        E.FanOffsetX = 0;
        makeCB = true;
    end
    
    % Size motors
    for j=1:length(E.Motor)
        Power = motorPowers{i}(j);
        E.Motor(j).Power = Power;
        
        switch E.Motor(j).Type
            case 'Turbine'
                if E.Ducted && ~strcmpi(E.Type,'DuctedFan')
                    sizeTurbineJet(E.Motor(j),E,ThrustTurb,Mach)
                elseif strcmpi(E.Type,'DuctedFan')    
                    sizeTurbine(E.Motor(j),Power);    
                else
                    sizeTurbine(E.Motor(j),Power);
                end
            case {'Electric','Generator'}
                sizeElectricMotor(E.Motor(j),Power); 
            otherwise
                error('Not supported motor type!')
        end
    end
    
    % Distance fan to the motor
    if ~isempty(E.Fan)
        FanMotorOffset = obj.Controller.getSetting('FanMotorOffset');
        if isnan(FanMotorOffset)
            FanMotorOffset = 0.1;
        end
        rootchord = E.Fan.RadialPositions(1)*(E.FanDiameter/2);
        E.FanMotorOffset = FanMotorOffset + rootchord*0.75; % Fan is at quarter chord of spinner
    end
       
    % Make centerbody
    if makeCB
        sizeCenterbody(obj,E)
    end
end


end

function makeCB = sizeDuct(obj,E,Thrust)
% Duct is sized prior to Fans, but after Propellers

Mach = obj.Aircraft.Requirements.CruiseMach;

% Create Nacelle object
NacelleSection = obj.Controller.getSetting('NacelleSection');
Nacelle = Revolution(obj.Controller,NacelleSection);

if ~isempty(Thrust) % Turbojet & Turbofan sizing routine
    Nacelle.RadiusMethod = 'Outer';

    DB = obj.Controller.getModuleHandle('Database');
    if strcmp(E.Type,'TurboFan')
        % use Raymer estimate instead of bad DB lookup
        engineDiameter = in2m(0.393*N2lbf(Thrust)^0.5*exp(0.04*E.BypassRatio));
        engineLength = in2m(2.22*N2lbf(Thrust)^0.4 * Mach^0.2);
    else
        engineDiameter = DB.getReferenceEngine2('Diameter','StaticThrust',Thrust/1000);
        engineLength = DB.getReferenceEngine2('Length','StaticThrust',Thrust/1000);
    end
    
    if isfield(obj.ModuleInput, 'engineDiameter')
        engineDiameter = obj.ModuleInput.engineDiameter;
    end
    if isfield(obj.ModuleInput, 'engineLength')
        engineLength = obj.ModuleInput.engineLength;
    end 
    
    if E.BypassRatio ~= 0 && engineDiameter > 1.5
        % Nacelle length linked with bypass ratio
        Nacelle.Length = engineDiameter*7/(E.BypassRatio^0.45*2+1); % Empirical estimation (JYB)
        makeCB = true;
    else
        Nacelle.Length = engineLength*1.19; % Ratio between motor and engine length is 1.19
        makeCB = true; % Only make the nacelle
    end
    Nacelle.Radius = engineDiameter/2;

    
else % Propeller sizing routine
    Nacelle.RadiusMethod = 'Inner';

    Nacelle.Radius = (E.Fan.Diameter +E.FanTipClearance)/2;

    AR = obj.Controller.getSetting('NacelleAspectRatio');
    if isnan(AR)
        AR = 2;
    end
    % temporary radius point - setting radius and then using diameter to determine length causes a dependent property update loop
    % this is a bad fix but a proper one is unknown as yet, eventual error will converge out
    Nacelle.RadiusPoint = Nacelle.Length*0.25;
    Nacelle.Length = Nacelle.Diameter/AR;
    makeCB = true;
end 

% Distance nacelle leading edge to the fan
FanDuctOffset = obj.Controller.getSetting('FanDuctOffset');
if isnan(FanDuctOffset)
    FanDuctOffset = 0.25;
end
E.FanOffsetX = Nacelle.Length*FanDuctOffset;
Nacelle.RadiusPoint = Nacelle.Length*FanDuctOffset;

% Define airfoil shape
thickness = obj.Controller.getSetting('TurboFanNacelleThicknessFraction')*Nacelle.Diameter;
Nacelle.Section.TcRatio = thickness/Nacelle.Length;

% Apply nacelle properties
NacelleTcRatio = obj.Controller.getSetting('NacelleTcRatio');
if ~isnan(NacelleTcRatio)
    Nacelle.Section.TcRatio = NacelleTcRatio;
end

% Place Nacelle in the Engine object
E.Nacelle = Nacelle;
end

function sizeCenterbody(obj,E)
% Create Centerbody object
CenterbodySection = obj.Controller.getSetting('TurboPropSection');
Centerbody = Revolution(obj.Controller,CenterbodySection);

% Define airfoil shape
if isempty(E.Fan) % Generator
    Centerbody.Section.TcRatio = 0.02;
    length_scale = 1;
else
    Centerbody.Section.TcRatio = 0.06;
    length_scale = 1.19;
end

% Design method
switch E.Type
    case 'DuctedFan'
        Centerbody.RadiusMethod = 'Middle';
    otherwise % case {'TurboFan','TurboProp','ElectroProp', 'TurboGen'}
        Centerbody.RadiusMethod = 'Inner';
end

Centerbody.Length = sum([E.Motor(:).Length])*length_scale;
Centerbody.Radius = max([E.Motor(:).Diameter])/2 * 1.1;

Centerbody.RadiusPoint = Centerbody.Length/2;

% Place Centerbody in the Engine object
E.Centerbody = Centerbody;
end


function sizeTurbineJet(Motor,Engine,Thrust,M) % Size by Thrust
% Turbojet ENGINE dimensions
% Raymer, equations 10.4-10.9
TotalDiameter = in2m(0.393*N2lbf(Thrust)^0.5*exp(0.04*Engine.BypassRatio));
TotalLength = in2m(2.22*N2lbf(Thrust)^0.4 * M^0.2);

Motor.Diameter = 0.6*TotalDiameter/exp(Engine.BypassRatio/10); % Empirical estimation (JYB)
Motor.Length = TotalLength - (Engine.FanOffsetX+Engine.FanMotorOffset);
end

function sizeTurbine(Motor,Power) % Size by Power
% Turboprop turbines (and generators)
% Raymer, Table 10.4:
Motor.Diameter = in2m(9.48*W2hp(Power)^0.120); 
Motor.Length = in2m(4.14*W2hp(Power)^0.373);
end

function sizeElectricMotor(Motor,Power)
% Dimensions based roughly on Siemens SP260D

% guess 50cm diameter @ 260kW
powers = [0.26 2 10]';
diameters = [0.5 0.6 0.9]';
% ft = fit(powers,diameters,'poly2');
% Motor.Diameter = ft(Power/1e6);
ft = fit(sqrt(powers),diameters,'poly2');
Motor.Diameter = ft(sqrt(Power/1e6));

% guess 30cm length @ 260kW
Motor.Length = (Power/1000)/(4400*pi*Motor.Diameter^2/4);
end


function sizeFan(obj,E,Fan)
if E.Ducted
    % Fan diameter based on internal diameter of the nacelle
    thickness = obj.Controller.getSetting('TurboFanNacelleThicknessFraction')*E.Nacelle.Diameter;
    Fan.Diameter = (E.Nacelle.Diameter-2*thickness)-E.FanTipClearance;
else 
    % hardcoded generator exceptions:
    E.Fan.Diameter = max([E.Motor(:).Diameter]);
    E.FanOffsetX = 0.05*E.Motor(1).Length;
end
Fan.NoBlades = 16;
Fan.SpinnerLength = Fan.Diameter/8;
end

function sizeProp(obj,Fan,ATM)
% Propeller diameter based on Maximum Propeller Tip Speed (Roskam)
Mtip = obj.Controller.getSetting('MaxPropTipMach');
if ~isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
    Fan.Diameter = sqrt(ATM.SpeedOfSound^2/(pi^2*(Fan.RPM/60)^2)*(Mtip^2 - obj.Aircraft.Requirements.CruiseMach^2));
else
    %diameter will be set at end of class 1 hybrid
end
Fan.SpinnerLength = Fan.SpinnerDiameter*0.5;
end

function err = FindLift(CL,CD,CDfit)
CDcalc = CDfit.DragPolarClean(CL);
err = CDcalc-CD;
end

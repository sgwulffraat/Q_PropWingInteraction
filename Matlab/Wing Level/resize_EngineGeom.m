% (Re)-estimate motor length, diameter and power
% Taken from estimateEngines

function Engines = resize_EngineGeom(obj)
    Engines = obj.Aircraft.findPart('Engine');
    noEngines = length(Engines);
% 
%     for i=1:noEngines
%         noMotors = length(Engines{1,i}.Motor);
%         for j = 1:noMotors
%             Engines{1,i}.Motor(j).Diameter =[];
%             Engines{1,i}.Motor(j).Length = [];         % reset
%     %        Engines{1,1}.Motor(1).Length = [];
%         end
%     end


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

    for i = 1:noEngines
        E = Engines{i};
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
    end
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
    
    



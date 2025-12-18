classdef AeroEngine < handle & matlab.mixin.Copyable
    
    properties  (SetAccess = private)
        name='defaultEngine';   % Engine name or type
        components=[];          % Array containing all components of the engine
        mass=0;                 % [kg] Total estimated engine mass
        SFC=[];                 % Array of structures containing SFC [g/N/s] and fuel mass flow mdotf [kg/s] values and the altitude [m], Mach number and temperature deviation dT [K] for which they were calculated.
        F=[];                   % Array of structures containing thrust F [kN], gross thrust F_g[kN] values and the altitude [m], Mach number and temperature deviation dT [K] for which they were calculated.
        Mach=[];                % [-] Design-point Mach number
        altitude=[];            % [m] Design-point altitude
        dT=0;                   % [K] Design-point temperature deviation
        
    end
    
    methods
        %% Constructor
        function obj = AeroEngine(name, options)
            %% Inputs
            %% name - Object name (e.g. 'GE90')
            %% options - structure of options, containing
            %%      type        - 'Turbofan' or 'Turbojet'
            %%      diameter    - [m] Inlet highlight diameter 
            %%      altitude    - [m] Design point altitude
            %%      Mach        - [-] Design point Mach number
            %%      diameter,altitude,Mach,FPRC,FPRD,LPCPR,HPCPR,tt4,CCPR,BPR,HPTStages,LPTStages)
            
            
            
            %% Set object name
            if isempty(name)
                obj.name = 'defaultEngine';
            else
                obj.name = name;
            end
            
            
            %% Check for empty options structure, replace with default (CFM56) if the case
            if isempty(options)
                options = obj.createCFM56options(); % Default to default CFM56 architecture if no options specified
            elseif numel(fieldnames(options))==1
                if ismember('name', fieldnames(options))
                    if strcmp(options.name, 'GE90')
                        options = obj.createGE90options(); % Load GE90 architecture if only GE90 name is given
                    elseif strcmp(options.name, 'CFM56')
                        options = obj.createCFM56options(); % Load CFM56 architecture if only CFM56 name is given
                    end
                end
            end
            
            %% Write design conditions to object properties
            if ~isfield(options, 'altitude') || isempty(options.altitude)
                options.altitude = 10000;   % [m] Assume standard altitude of 10km if none is specified
            end
            if ~isfield(options, 'Mach') || isempty(options.Mach)
                options.Mach = 0.85;        % [-] Assume standard Mach number of 0.85 if none is specified
            end
            if ~isfield(options, 'dT') || isempty(options.dT)
                options.dT = 0;             % [K] Assume no temperature deviation from ISA if none is specified
            end
            obj.altitude    = options.altitude;
            obj.Mach        = options.Mach;
            obj.dT          = options.dT;
            
            %% Build engine
            buildAeroEngine(obj, options);
            obj.components = order_engine_array(obj.components);
            
            
        end
        
        
        %% Components constructor
        function buildAeroEngine(obj, options)
            %% Inlet
            if ~isfield(options, 'inlet')
                options.inlet=[];
            end
            if (~isfield(options, 'diameter') || isempty(options.diameter)) && (~isfield(options.inlet, 'diameter') || isempty(options.inlet.diameter))
                options.inlet.diameter=1;
            elseif (~isfield(options.inlet, 'diameter') || isempty(options.inlet.diameter)) && (isfield(options, 'diameter') && ~isempty(options.diameter))
                options.inlet.diameter = options.diameter;
            end
            buildInlet(obj, options.inlet);
            
            %% Fans
            if isfield(options,'fan')
                if length(options.fan)>1
                    for i=1:length(options.fan)
                        buildFan(obj, options.fan(i));
                    end
                else
                    buildFan(obj, options.fan);
                end
            end
            
            %% Compressors
            if isfield(options,'compressor')
                if length(options.compressor)>1
                    for i=1:length(options.compressor)
                        buildCompressor(obj, options.compressor(i));
                    end
                else
                    buildCompressor(obj, options.compressor);
                end
            end
            
            %% Combustors
            if ~isfield(options,'combustor')
                options.combustor = [];
            end
            if length(options.combustor)>1
                for i=1:length(options.combustor)
                    buildCombustor(obj, options.combustor(i));
                end
            else
                buildCombustor(obj, options.combustor);
            end
            
            %% Turbines
            if isfield(options,'turbine')
                if length(options.turbine)>1
                    for i=1:length(options.turbine)
                        buildTurbine(obj, options.turbine(i));
                    end
                else
                    buildTurbine(obj, options.turbine);
                end
            end
            
            %% Nozzle
            if ~isfield(options,'nozzle')
                options.nozzle = [];
            end
            if length(options.nozzle)>1
                for i=1:length(options.nozzle)
                    buildNozzle(obj, options.nozzle(i));
                end
            else
                buildNozzle(obj, options.nozzle);
            end
            
            %% Ducts
            if isfield(options,'duct')
                if length(options.duct)>1
                    for i=1:length(options.duct)
                        buildDuct(obj, options.duct(i));
                    end
                else
                    buildDuct(obj, options.duct);
                end
            end
            
            %% Flow
            if ~isfield(options,'flow')
                options.flow.hasAmbient = true;
            end
            
            for i=1:length(options.flow)
                if options.flow(i).hasAmbient == true
                    options.flow(i).Mach = options.Mach;
                    options.flow(i).altitude = options.altitude;
                end
                buildFlow(obj, options.flow(i));
            end
            
            %% Shafts
            if ~isfield(options,'shaft')
                options.shaft.innermost = true;
            end
            if length(options.shaft)>1
                for i=1:length(options.shaft)
                    buildShaft(obj, options.shaft(i));
                end
            else
                options.shaft.innermost = true; % Shaft must be innermost in case of only single shaft
                buildShaft(obj, options.shaft);
            end
            
            %% Frames
            if isfield(options,'frame')
                if length(options.frame)>1
                    for i=1:length(options.frame)
                        buildFrame(obj, options.frame(i));
                    end
                else
                    buildFrame(obj, options.frame);
                end
            end
                
        end
        
        %% Inlet constructor
        function buildInlet(obj, options_inlet)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_inlet, 'eta') || isempty(options_inlet.eta)
                options_inlet.eta = 0.98; % Assumption
            end
            if ~isfield(options_inlet, 'M_ax_out') || isempty(options_inlet.M_ax_out)
                options_inlet.M_ax_out = 0.6; % Lolis (2014), pg. 71
            end
            if ~isfield(options_inlet, 'name') || isempty(options_inlet.name)
                options_inlet.name = 'Intake';
            end
            if ~isfield(options_inlet, 'flow') || isempty(options_inlet.flow)
                options_inlet.flow = 1;
            end                
            if ~isfield(options_inlet, 'stat_out') || isempty(options_inlet.stat_out)
                options_inlet.stat_out = 2;
            end
            if ~isfield(options_inlet, 'HT_in') || isempty(options_inlet.HT_in)
                options_inlet.HT_in = 0;
            end
            if ~isfield(options_inlet, 'HT_out') || isempty(options_inlet.HT_out)
                options_inlet.HT_out = 0.2;
            end
            if ~isfield(options_inlet, 'diameter') || isempty(options_inlet.diameter)
                options_inlet.diameter = 1;
            end

            inlet_obj = Inlet(options_inlet.name, options_inlet.flow, options_inlet.eta, options_inlet.diameter, options_inlet.M_ax_out, 1, options_inlet.stat_out);
            setHT_in(inlet_obj, options_inlet.HT_in);
            setHT_out(inlet_obj, options_inlet.HT_out);
            obj.components{length(obj.components)+1} = inlet_obj;
        end
        
        %% Compressor constructor
        function buildCompressor(obj, options_comp)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_comp, 'name') || isempty(options_comp.name)
                options_comp.name = 'DefaultCompressor';
            end
            if ~isfield(options_comp, 'flow') || isempty(options_comp.flow)
                options_comp.flow = 1;
            end
            if ~isfield(options_comp, 'stat_in') || isempty(options_comp.stat_in)
                options_comp.stat_in = 2;
            end
            if ~isfield(options_comp, 'stat_out') || isempty(options_comp.stat_out)
                options_comp.stat_out = str2num([num2str(options_comp.stat_in) '1']);
            end
            if ~isfield(options_comp, 'shaft') || isempty(options_comp.shaft)
                options_comp.shaft = 1;
            end
            if ~isfield(options_comp, 'eta') || isempty(options_comp.eta)
                options_comp.eta = 0.98; % Estimate
            end
            if ~isfield(options_comp, 'PR') || isempty(options_comp.PR)
                options_comp.PR = 1.5; % Estimate
            end
            if ~isfield(options_comp, 'V_ax_out') || isempty(options_comp.V_ax_out)
                options_comp.V_ax_out = []; % [m/s] 
            end
            if ~isfield(options_comp, 'material') || isempty(options_comp.material)
                options_comp.material = 'steel';
            end
            if ~isfield(options_comp, 'Nstages') || isempty(options_comp.Nstages)
                options_comp.Nstages = 1;
            end
            
            comp_obj = Axialcompressor(options_comp.name, options_comp.flow, options_comp.stat_in, options_comp.stat_out, options_comp.shaft, 'compressor', options_comp.eta, options_comp.PR, options_comp.V_ax_out, options_comp.material, options_comp.Nstages);
            obj.components{length(obj.components)+1} = comp_obj;
            if isfield(options_comp, 'alpha_out') && ~isempty(options_comp.alpha_out)
                setalphaOut(comp_obj, options_comp.alpha_out); % [rad]
            end
        end
        
        %% Combustor constructor
        function buildCombustor(obj, options_comb)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_comb, 'name') || isempty(options_comb.name)
                options_comb.name = 'DefaultCombustor';
            end
            if ~isfield(options_comb, 'flow') || isempty(options_comb.flow)
                options_comb.flow = 1;
            end
            if ~isfield(options_comb, 'stat_in') || isempty(options_comb.stat_in)
                options_comb.stat_in = 2;
            end
            if ~isfield(options_comb, 'stat_out') || isempty(options_comb.stat_out)
                options_comb.stat_out = str2num([num2str(options_comb.stat_in) '1']);
            end
            if ~isfield(options_comb, 'tt_out') || isempty(options_comb.tt_out)
                options_comb.tt_out= 1300; % [K]
            end
            if ~isfield(options_comb, 'eta') || isempty(options_comb.eta)
                options_comb.eta = 0.98; % Estimate
            end
            if ~isfield(options_comb, 'PR') || isempty(options_comb.PR)
                options_comb.PR = 0.95; % Estimate
            end
            if ~isfield(options_comb, 'fueltype') || isempty(options_comb.fueltype)
                options_comb.fueltype = 1; % selector for Kerosene
            end
            if ~isfield(options_comb, 't_res') || isempty(options_comb.t_res)
                options_comb.t_res = 0.001; % [s] Estimate
            end
            
            %% Build combustor object
            comb_obj = Combustor(options_comb.name, options_comb.flow, options_comb.tt_out, options_comb.t_res, options_comb.fueltype, options_comb.stat_in, options_comb.stat_out, options_comb.PR, options_comb.eta);
            
            %% Add object to components array
            obj.components{length(obj.components)+1} = comb_obj;
        end
        
        %% Turbine constructor
        function buildTurbine(obj, options_turb)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_turb, 'name') || isempty(options_turb.name)
                options_turb.name = 'DefaultTurbine';
            end
            if ~isfield(options_turb, 'flow') || isempty(options_turb.flow)
                options_turb.flow = 1;
            end
            if ~isfield(options_turb, 'stat_in') || isempty(options_turb.stat_in)
                options_turb.stat_in = 2;
            end
            if ~isfield(options_turb, 'stat_out') || isempty(options_turb.stat_out)
                options_turb.stat_out = str2num([num2str(options_turb.stat_in) '1']);
            end
            if ~isfield(options_turb, 'shaft') || isempty(options_turb.shaft)
                options_turb.shaft = 1;
            end
            if ~isfield(options_turb, 'eta') || isempty(options_turb.eta)
                options_turb.eta = 0.98; % Estimate
            end
            if ~isfield(options_turb, 'V_ax_out') || isempty(options_turb.V_ax_out)
                options_turb.V_ax_out = []; % [m/s] Guess
            end
            if ~isfield(options_turb, 'Nstages') || isempty(options_turb.Nstages)
                options_turb.Nstages = 1;
            end

            
            %% Build turbine object
            turb_obj = Axialturbine(options_turb.name, options_turb.flow, options_turb.shaft, options_turb.stat_in, options_turb.stat_out, options_turb.eta, options_turb.Nstages);
            setVaxOut(turb_obj, options_turb.V_ax_out);
            if isfield(options_turb, 'alpha_out') && ~isempty(options_turb.alpha_out)
                setAlphaOut(turb_obj, options_turb.alpha_out); % [rad]
            end
            
            %% Add object to components array
            obj.components{length(obj.components)+1} = turb_obj;
        end
        
        %% Nozzle constructor
        function buildNozzle(obj, options_nozzle)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_nozzle, 'eta') || isempty(options_nozzle.eta)
                options_nozzle.eta = 0.98; % Assumption
            end
            if ~isfield(options_nozzle, 'name') || isempty(options_nozzle.name)
                options_nozzle.name = 'Nozzle';
            end
            if ~isfield(options_nozzle, 'flow') || isempty(options_nozzle.flow)
                options_nozzle.flow = 1;
            end                
            if ~isfield(options_nozzle, 'stat_in') || isempty(options_nozzle.stat_in)
                options_nozzle.stat_in = 7;
            end
            if ~isfield(options_nozzle, 'stat_out') || isempty(options_nozzle.stat_out)
                options_nozzle.stat_out = 8;
            end

            %% Build nozzle object
            nozzle_obj = Nozzle(options_nozzle.name, options_nozzle.flow, options_nozzle.stat_in, options_nozzle.stat_out, options_nozzle.eta);
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = nozzle_obj;
        end
        
        %% Duct constructor
        function buildDuct(obj, options_duct)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_duct, 'PR') || isempty(options_duct.PR)
                options_duct.PR = 0.98; % Assumption
            end
            if ~isfield(options_duct, 'name') || isempty(options_duct.name)
                options_duct.name = 'Duct';
            end
            if ~isfield(options_duct, 'flow') || isempty(options_duct.flow)
                options_duct.flow = 1;
            end                
            if ~isfield(options_duct, 'stat_in') || isempty(options_duct.stat_in)
                options_duct.stat_in = 5;
            end
            if ~isfield(options_duct, 'stat_out') || isempty(options_duct.stat_out)
                options_duct.stat_out = 7;
            end

            %% Build duct object
            duct_obj = Duct(options_duct.name, options_duct.flow, options_duct.stat_in, options_duct.stat_out, options_duct.PR);
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = duct_obj;
        end
        
        %% Flow constructor
        function buildFlow(obj, options_flow)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_flow, 'hasAmbient') || isempty(options_flow.hasAmbient)
                options_flow.hasAmbient = false;
            end
            if ~isfield(options_flow, 'name') || isempty(options_flow.name)
                options_flow.name = 'Flow';
            end
            if ~isfield(options_flow, 'flow') || isempty(options_flow.flow)
                options_flow.flow = 1;
            end                
            if ~isfield(options_flow, 'stations') || isempty(options_flow.stations)
                options_flow.stations = [];
            end
            
            if options_flow.hasAmbient == true
                [T_a, a_a, p_a, rho_a] = atmosisa(options_flow.altitude);
                if isfield(options_flow, 'MassFrac') && ~isempty(options_flow.MassFrac) && length(options_flow.MassFrac)== 5
                    MassFrac_amb = options_flow.MassFrac;
                else
                    MassFrac_amb = [0.7547 0.2320 0.0128 0.00046 0];
                end
                %% Set Flow conditions
                V_flight = options_flow.Mach * a_a;
                mdot = [];
                static.p=p_a;
                static.T=T_a;
                gasprop_a = getGasProp(static.T, MassFrac_amb);
                        R_a = gasprop_a(3);
                        gamma_a = gasprop_a(2);
                total.T = static.T * (1 + (gamma_a -1)/2 * options_flow.Mach^2); % Gas turbine theory Eq. 3.11
                total.p = static.p * (1 + (gamma_a - 1)/2 * options_flow.Mach^2)^(gamma_a/(gamma_a-1)); % Gas turbine theory Eq. 3.10B assuming 100% efficiency (as this is the ambient total pressure)
                ambient = Station('Ambient conditions', 1, static, total, mdot);
                updateV(ambient, V_flight);
                updateMassFrac(ambient, MassFrac_amb);
                totaltostatic(ambient);
                options_flow.stations = [ambient, options_flow.stations];
            end

            %% Build flow object
            flow_obj = Flow(options_flow.name, options_flow.flow, options_flow.stations);
            flow_obj.hasAmbient = options_flow.hasAmbient;
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = flow_obj;
        end
        
        %% Shaft constructor
        function buildShaft(obj, options_shaft)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_shaft, 'name') || isempty(options_shaft.name)
                options_shaft.name = 'Shaft';
            end
            if ~isfield(options_shaft, 'shaft') || isempty(options_shaft.shaft)
                options_shaft.shaft = 1;
            end
            if ~isfield(options_shaft, 'eta') || isempty(options_shaft.eta)
                options_shaft.eta = 0.99; % Guesstimate (Mechanical efficiency)
            end
            if ~isfield(options_shaft, 'spacing') || isempty(options_shaft.spacing)
                options_shaft.spacing = convlength(0.2, 'in', 'm');    % [m] Distance between shafts (inner radius of outer shaft minus outer radius of inner shaft) Source: Onat Klees 1979 p36
            end
            if ~isfield(options_shaft, 'innermost') || isempty(options_shaft.innermost)
                options_shaft.innermost = false;
            end
            if ~isfield(options_shaft, 'radius_ratio') || isempty(options_shaft.radius_ratio)
                options_shaft.radius_ratio = 0.75; % [-] Guesstimate of shaft inner/outer radius ratio
            end
            
            %% Build shaft object
            shaft_obj = Shaft(options_shaft.name, options_shaft.shaft, options_shaft.eta, options_shaft.spacing);
            if isfield(options_shaft, 'innermost') && options_shaft.innermost == true
                shaft_obj.innermost = true;
                shaft_obj.radius_ratio = options_shaft.radius_ratio; 
            end
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = shaft_obj;
        end
        
        %% Frame constructor
        function buildFrame(obj, options_frame)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_frame, 'name') || isempty(options_frame.name)
                options_frame.name = 'Frame';
            end
            if ~isfield(options_frame, 'type') || isempty(options_frame.type)
                options_frame.type = 'IF';
            end
            if ~isfield(options_frame, 'flow') || isempty(options_frame.flow)
                options_frame.flow = 1; 
            end
            if ~isfield(options_frame, 'station') || isempty(options_frame.station)
                options_frame.station = 4;  
            end
            
            
            %% Build frame object
            frame_obj = Frame(options_frame.name, options_frame.type, options_frame.flow, options_frame.station);
            
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = frame_obj;
        end
        
        %% Fan constructor
        function buildFan(obj, options_fan)
            %% Check presence of all settings, set to default values if absent
            if ~isfield(options_fan, 'name') || isempty(options_fan.name)
                options_fan.name = 'Frame';
            end
            if ~isfield(options_fan, 'flow') || isempty(options_fan.flow)
                options_fan.flow = 1; 
            end
            if ~isfield(options_fan, 'shaft') || isempty(options_fan.shaft)
                options_fan.shaft = 1; 
            end
            if ~isfield(options_fan, 'flow_bp') || isempty(options_fan.flow_bp)
                options_fan.flow_bp = 2; 
            end
            if ~isfield(options_fan, 'stat_in') || isempty(options_fan.stat_in)
                options_fan.stat_in = 2;  
            end
            if ~isfield(options_fan, 'stat_out') || isempty(options_fan.stat_out)
                options_fan.stat_out = 21;  
            end
            if ~isfield(options_fan, 'stat_out_bp') || isempty(options_fan.stat_out_bp)
                options_fan.stat_out_bp = 12;  
            end
            if ~isfield(options_fan, 'PRC') || isempty(options_fan.PRC)
                options_fan.PRC = 1.6;  
            end
            if ~isfield(options_fan, 'PRD') || isempty(options_fan.PRD)
                options_fan.PRD = 1.6;  
            end
            if ~isfield(options_fan, 'BPR') || isempty(options_fan.BPR)
                options_fan.BPR = 5;  
            end
            if ~isfield(options_fan, 'eta') || isempty(options_fan.eta)
                options_fan.eta = 0.9;  
            end
            if ~isfield(options_fan, 'material') || isempty(options_fan.material)
                options_fan.material = 'titanium';  
            end
            if ~isfield(options_fan, 'M_out') || isempty(options_fan.M_out)
                options_fan.M_out = 0.6; %[-] Acc to Lolis (2014), pg71
            end
            if ~isfield(options_fan, 'dimrel') || isempty(options_fan.dimrel)
                options_fan.dimrel = 'tip';
            end
            if ~isfield(options_fan, 'dimrel_fac') || isempty(options_fan.dimrel_fac)
                options_fan.dimrel_fac = 1;
            end
            if ~isfield(options_fan, 'alpha_out_core') || isempty(options_fan.alpha_out_core)
                options_fan.alpha_out_core = deg2rad(30);
            end
            if ~isfield(options_fan, 'alpha_out_bypass') || isempty(options_fan.alpha_out_bypass)
                options_fan.alpha_out_bypass = 0;
            end
            
            %% Build frame object
            fan_obj = Fan_MIME(options_fan.name, options_fan.flow, options_fan.flow_bp, options_fan.shaft, options_fan.stat_in, options_fan.stat_out, options_fan.stat_out_bp, options_fan.PRC, options_fan.PRD, options_fan.BPR, options_fan.eta, options_fan.material, options_fan.M_out, options_fan.dimrel, options_fan.dimrel_fac, options_fan.alpha_out_core, options_fan.alpha_out_bypass);
            
            %% Add object to component array
            obj.components{length(obj.components)+1} = fan_obj;
        end
        
        
        %% Design point calculation
        function onDesignCalc(obj)
            %% Performs aerodynamic calculations for on-design conditions
            %% Settings


            %% Initialise counter
            i=1;
            greenlight = false;
            greenlight_shaft = false;

            %% Calculate every component
            while i<=length(obj.components)
                if isa(obj.components{i}, 'Inlet')
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_obj = obj.components{j};
                        end
                    end
                    clear j

                    %% Calculate post-Inlet conditions
                    [obj.components{i}] = aerocalc(obj.components{i}, flow_obj);
                    i = i+1;
                    clear flow_obj;


                elseif isa(obj.components{i}, 'Axialcompressor')
                    %% Find and set flow_object
                    prev_component = [];
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_object         = obj.components{j};
                        elseif isa(obj.components{j}, 'Flow') && obj.components{j}.number == 99
                            flow_object_bleed   = obj.components{j};
                        elseif isa(obj.components{j}, 'Shaft') && obj.components{j}.number == obj.components{i}.Shaft
                            shaft_object        = obj.components{j};
                        elseif (isa(obj.components{j}, 'Fan_MIME') || isa(obj.components{j}, 'Axialcompressor')) && obj.components{j}.station_out == obj.components{i}.station_in
                            prev_component      = obj.components{j};
                        end
                    end
                    %% Perform aerocalc
                    [obj.components{i}] = aerocalc_Pini2(obj.components{i}, flow_object, flow_object_bleed, shaft_object, prev_component);
                    i = i+1;
                    clear flow_object flow_object_bleed shaft_object;


                elseif isa(obj.components{i}, 'Fan_MIME')
                    %% Find and set flow_object
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_object = obj.components{j};
                        elseif isa(obj.components{j}, 'Flow') && obj.components{j}.number == obj.components{i}.Flow_bp
                            flow_object_bypass = obj.components{j};
                        elseif isa(obj.components{j}, 'Shaft') && obj.components{j}.number == obj.components{i}.Shaft
                            shaft_object = obj.components{j};
                        end
                    end
                    %% Perform aerocalc
                    [obj.components{i}] = aerocalc(obj.components{i}, flow_object, flow_object_bypass, shaft_object);
                    i = i+1;
                    clear flow_object flow_object_bypass shaft_object;





                elseif isa(obj.components{i}, 'Combustor')
                    %% Find and set flow_object
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_object = obj.components{j};
                        end
                    end
                    %% Perform aerocalc
                    [obj.components{i}] = aerocalc(obj.components{i}, flow_object);
                    i = i+1;
                    clear flow_object;


                elseif isa(obj.components{i}, 'Axialturbine')
                    %% Find and set flow_object
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_object = obj.components{j};
                        elseif isa(obj.components{j}, 'Flow') && 99 == obj.components{j}.number
                            flow_object_bleed = obj.components{j};
                        elseif isa(obj.components{j}, 'Shaft') && obj.components{i}.Shaft == obj.components{j}.number
                            shaft_object = obj.components{j};
                        end
                    end
                    %% Perform aerocalc
%                     [obj.components{i}] = totalcalc(obj.components{i}, flow_object, flow_object_bleed, shaft_object);
                    [obj.components{i}] = aerocalc_Pini(obj.components{i}, flow_object, flow_object_bleed, shaft_object);
                    i = i+1;
                    clear flow_object flow_object_bleed shaft_object;


                elseif isa(obj.components{i}, 'Duct')
                    %% Find appropriate Flow
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_ident = j;
                        end
                    end
                    % Run aerocalc for duct
                    [obj.components{i}] = aerocalc(obj.components{i}, obj.components{flow_ident});
                    i = i+1;
                    clear flow_ident;


                elseif isa(obj.components{i}, 'Nozzle')
                    %% Find appropriate Flow
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_ident = j;
                        end
                        if isa(obj.components{j}, 'Flow') && obj.components{j}.hasAmbient
                            flow_amb_ident = j;
                        end
                    end

                    [obj.components{i}] = aerocalc(obj.components{i}, obj.components{flow_ident}, obj.components{flow_amb_ident});
                    i = i+1;
                    clear flow_ident flow_amb_ident;


                elseif isa(obj.components{i}, 'Flow') && obj.components{i}.number == 99
                    [obj.components{i}, bleed_error, ~] = calcBleed(obj.components{i});
                    %% Give greenlight when maximum bleed massflow error is below 0.5\%
                    if greenlight == true && abs(bleed_error) < 5e-3 && greenlight_shaft == true
                        i=i+1;
                    elseif abs(bleed_error) < 5e-3 
                        disp(['Iteration finished: bleed error is ' num2str(100*bleed_error,3) '%'])
                        %i = i+1;
                        i=1;
                        disp(['Start next iteration'])
                        greenlight = true;

                    else
                        disp(['Bleed error is ' num2str(100*bleed_error,3) '%'])
                        disp('Iterating for bleed air convergence')
                        i = 1;
                        greenlight = false;

                    end
                    greenlight_shaft = [];

                    clear bleed_error

                elseif isa(obj.components{i}, 'Frame')
                    %% Find appropriate Flow
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.Flow == obj.components{j}.number
                            flow_ident = j;
                        end
                    end

                    [obj.components{i}] = aerocalc(obj.components{i}, obj.components{flow_ident});
                    i = i+1;
                    clear flow_ident;

                elseif isa(obj.components{i}, 'Shaft')
                    %% Find and set flow_object
                    for j=1:length(obj.components)
                        if isa(obj.components{j}, 'Flow') && obj.components{i}.stations(1).Flow == obj.components{j}.number
                            flow_object = obj.components{j};
                        end

                        if obj.components{i}.innermost == false
                            if isa(obj.components{j}, 'Shaft') && obj.components{j}.number == (obj.components{i}.number + 1)
                                obj.components{i}.diameter_inner = obj.components{j}.diameter + 2 * obj.components{i}.shaftspacing;
                            end
                        end
                    end
                    %% Perform aerocalc
                    RPM_old = obj.components{i}.RPM;
                    [obj.components{i}] = aerocalc(obj.components{i}, flow_object);
                    if abs((obj.components{i}.RPM - RPM_old)/RPM_old)<0.1%0.05
                        if isempty(greenlight_shaft) || greenlight_shaft ~= false
                            greenlight_shaft = true;
                        end
                        disp([obj.components{i}.name ' speed converged to ' num2str(obj.components{i}.RPM,5) 'RPM, error is ' num2str(100*abs((obj.components{i}.RPM - RPM_old)/RPM_old),3) '%'])
                    else
                        greenlight_shaft = false;
                        disp([obj.components{i}.name ' new speed is ' num2str(obj.components{i}.RPM,5) 'RPM, error is ' num2str(100*abs((obj.components{i}.RPM - RPM_old)/RPM_old),3) '%'])
                    end
                    i = i+1;
                    clear flow_object;

                else % Should cover all methods which do not need to be calculated for the cycle analysis
                    i = i+1;

                end

            end



            %% Plot pressure and temperature for the various flows
%             if plotvar == true
                % flowpathplothandles=[];
                % flowparameterplothandles=[];
                % for i=1:length(obj.components)
                    % if isa(obj.components{i}, 'Flow') && obj.components{i}.number ~=99
                        % %% Initialise storage variables
                        % pt = [];
                        % Tt = [];
                        % station_n = [];
                        % data = [];
                        % station_c = {};
                        % xlocs = [];
                        % rmeans = [];
                        % drs = [];
                        % r_ins = [];
                        % r_outs = [];
                        % stat_name = [];
                        % %% Load variables
                        % for j=1:length(obj.components{i}.stations)
                            % pt(j,1) = obj.components{i}.stations(j).total.p;
                            % Tt(j,1) = obj.components{i}.stations(j).total.T;
                            % station_n(j,1) = obj.components{i}.stations(j).number;
                            % station_c{j,1} = num2str(obj.components{i}.stations(j).number);
                            % stat_name{j,1} = num2str(obj.components{i}.stations(j).name);
                            % if ~isempty(obj.components{i}.stations(j).x_loc)
                                % xlocs(j)    = obj.components{i}.stations(j).x_loc;
                            % else
                                % xlocs(j)    = 0;
                            % end
                            % if ~isempty(obj.components{i}.stations(j).r_mean)
                                % rmeans(j)   = obj.components{i}.stations(j).r_mean;
                            % else
                                % rmeans(j)   = 0;
                            % end
                            % if ~isempty(obj.components{i}.stations(j).area)
                                % areas(j)    = obj.components{i}.stations(j).area;
                                % if rmeans(j) ~= 0
                                    % drs(j)      = areas(j) / (2 * pi() * rmeans(j));
                                % else
                                    % drs(j) = 0;
                                % end
                                % r_ins(j)    = rmeans(j) - 0.5 * drs(j);
                                % r_outs(j)   = rmeans(j) + 0.5 * drs(j);
                            % else
                                % areas(j) = 0;
                                % r_ins(j) = 0;
                                % r_outs(j)= 0;
                            % end

                        % end

                        % %data_unsorted = [station_n, pt, Tt];
                        % station_c = sort(station_c);
                        % stat_names = [];
                        % for j=1:length(station_c)
                            % for k=1:length(station_n)
                                % if strcmp(station_c{j}, num2str(station_n(k)))
                                    % data(j,1) = station_n(k,1);
                                    % data(j,2) = pt(k,1);
                                    % data(j,3) = Tt(k,1);
                                    % stat_names{j,1} = stat_name{k,1};
                                % end
                            % end
                        % end

% %                         %% Plot total pressure
% %                         hold on
% %                         figure(10*i+1)
% %                         plot(data(:,2));
% %                         title([ obj.components{i}.name ' total pressure']);
% %                         ylabel('Total pressure [Pa]');
% % 
% %                         %% Plot total temperature
% %                         figure(10*i+2)
% %                         plot(data(:,3));
% %                         title([obj.components{i}.name ' total temperature']);
% %                         ylabel('Total temperature [K]');

                        % %% Plot flowpath cross-section
                        % figure(10*i+3)
                        % radii_sort = sortrows([xlocs', r_ins', r_outs']);
                        % xlocs_sort = radii_sort(:,1);
                        % r_ins_sort = radii_sort(:,2);
                        % r_outs_sort = radii_sort(:,3);
                        % plot(xlocs_sort, r_ins_sort, 'b', xlocs_sort, r_outs_sort, 'k', xlocs_sort, -r_ins_sort, 'b', xlocs_sort, -r_outs_sort, 'k');
                        % %plot(xlocs, r_outs);
                        % title([obj.components{i}.name ' inner and outer radii']);
                        % xlabel('x-location from inlet face [m]');
                        % ylabel('Local radius [m]');
                        % ax=gca;
                        % ax.DataAspectRatioMode  = 'manual';
                        % ax.DataAspectRatio      = [1 1 1];
                        % text(xlocs_sort, 0.*r_outs_sort, stat_names, 'Rotation', 90, 'HorizontalAlignment', 'center', 'FontSize', 6);
                        % hold off
                        % flowpathplothandles=[flowpathplothandles, 10*i+3];


                        
                        % xloc    =[];
                        % area    =[];
                        % rho     = [];
                        % pt      = [];
                        % tt      = [];
                        % p       = [];
                        % t       = [];
                        % for j = 1:length(obj.components{i}.stations)
                            % if ~isempty(obj.components{i}.stations(1,j).area)
                                % area(j)=obj.components{i}.stations(1,j).area;
                            % end
                            % rho(j)  = obj.components{i}.stations(1,j).rho;
                            % pt(j)   = obj.components{i}.stations(1,j).total.p;
                            % tt(j)   = obj.components{i}.stations(1,j).total.T;
                            % p(j)    = obj.components{i}.stations(1,j).static.p;
                            % t(j)    = obj.components{i}.stations(1,j).static.T;
                            % if ~isempty(obj.components{i}.stations(1,j).x_loc)
                                % xloc(j) = obj.components{i}.stations(1,j).x_loc;
                            % end
                        % end
                        % sorted_ovdata   = sortrows([xloc', area',rho', pt', tt', p', t']);
                        % area    = sorted_ovdata(:,2);
                        % rho     = sorted_ovdata(:,3);
                        % pt      = sorted_ovdata(:,4);
                        % tt      = sorted_ovdata(:,5);
                        % p       = sorted_ovdata(:,6);
                        % t       = sorted_ovdata(:,7);
                        % %% Plot assorted flow parameters
                        % hold on
                        % figure(10*i+4)
                        % title([obj.components{i}.name ' flow parameters']);
                        % subp_Arho   = subplot(3,1,1);
                        % subp_p      = subplot(3,1,2);
                        % subp_t      = subplot(3,1,3);
                        % plot(subp_Arho, [1:length(area)], area, [1:length(rho)], rho)
                        % title(subp_Arho, 'Area, static density')
                        % legend(subp_Arho, 'Area', 'Static density')
                        % xlabel(subp_Arho, 'xth station');
                        % ylabel(subp_Arho, 'Local flow area [m^2], local density [kg/m^3]');
                        % plot(subp_p, [1:length(pt)], pt, [1:length(p)], p)
                        % title(subp_p, 'Pressure')
                        % legend(subp_p, 'Total pressure', 'Static pressure')
                        % xlabel(subp_p, 'xth station');
                        % ylabel(subp_p, 'Pressure [Pa]');
                        % plot(subp_t, [1:length(tt)], tt, [1:length(t)], t)
                        % title(subp_t, 'Temperature')
                        % legend(subp_t, 'Total temperature', 'Static temperature')
                        % xlabel(subp_t, 'xth station');
                        % ylabel(subp_t, 'Temperature [K]');
                        % hold off
                        % flowparameterplothandles=[flowparameterplothandles, 10*i+4];



                    % end
                % end
%             end


            %% Sum thrust and fuel consumption
            mdotf = 0;
            total_thrust = 0;
            total_thrust_gross = 0;
            for i=1:length(obj.components)
                if isa(obj.components{i}, 'Combustor')
                    mdotf = mdotf + obj.components{i}.mdotf;
                elseif isa(obj.components{i}, 'Nozzle')
                    total_thrust = total_thrust + obj.components{i}.F;
                    total_thrust_gross = total_thrust_gross + obj.components{i}.F_g;
                end
            end
            total_thrust_out = total_thrust/1000; % [kN]
            total_thrust_out_gross = total_thrust_gross/1000; % [kN]
            


            %% Write found thrusts to object properties
            obj.F(1).F          = total_thrust_out;         % [kN] Total engine thrust on-design
            obj.F(1).F_g        = total_thrust_out_gross;   % [kN] Total engine gross thrust on-design
            obj.F(1).dT         = obj.dT;                   % [K] On-design temperature difference
            obj.F(1).altitude   = obj.altitude;             % [m] On-design altitude 
            obj.F(1).Mach       = obj.Mach;                 % [-] On-design Mach number
            %% Write found fuel flow rates to object properties
            obj.SFC(1).SFC      = 1000*mdotf/total_thrust_out;  % [g/kN/s] Total engine specific fuel flow rate on-design
            obj.SFC(1).mdotf    = mdotf;                        % [kN] Total engine fuel massflow rate on-design
            obj.SFC(1).dT       = obj.dT;                       % [K] On-design temperature difference
            obj.SFC(1).altitude = obj.altitude;                 % [m] On-design altitude 
            obj.SFC(1).Mach     = obj.Mach;                     % [-] On-design Mach number
            

            
            
            

            disp(['Total thrust is ' num2str(total_thrust_out,3) 'kN'])
            disp(['Fuel flow rate is ' num2str(mdotf,3) 'kg/s'])
            disp(['SFC is ' num2str(1000*mdotf/total_thrust_out,3) 'g/kN/s'])
        end
        
        %% Mass estimation
        function massCalc(obj)
            %% Calls mass estimations routines of all components

            %% Sum total mass
            mass_total = 0;
%             piechart_data = [];
%             piechart_labels = {};
            for i = 1:length(obj.components)
                if any(strcmp(methods(obj.components{i}), 'getmass'))
                    getmass(obj.components{i});
                    mass_total = mass_total + obj.components{i}.mass;
%                     disp(['Mass estimate of component ' obj.components{i}.name ' is ' num2str(obj.components{i}.mass,3) 'kg.']);
                    if ~isempty(obj.components{i}.mass)
                        piechart_data = [piechart_data, obj.components{i}.mass];
                    else
                        piechart_data = [piechart_data, 0];
                    end
%                     piechart_labels = [piechart_labels, [obj.components{i}.name '=' num2str(obj.components{i}.mass,3) '[kg]']];
                end
            end
            
            obj.mass=mass_total;
            disp(['Total engine mass is estimated to be ' num2str(mass_total,3) 'kg.']);
% %             if plotvar == true
%                 hold on
%                 if ishandle(999)
%                     close(999)
%                 end
% %                 figure(999)
%                 figure
% %                 piechart_data
% %                 piechart_labels
%                 pie(piechart_data, ones(1,length(piechart_data)), piechart_labels);
%                 title(['Total engine mass breakdown [kg]']);
%                 hold off
% %             end

        end
        
        %% Off-design calculation
        function offDesignCalc(obj, h_off, M_off, dT_off)
            %% Method to estimate off-design performance of Aero-Engine object using total-properties cycle calculation
            %% Follows a generalised version of the approach of the current ``off-design engine model''
            
            %% Find off-design ambient conditions
            
            %% Find the number of controls
            no_of_controls  = 0;
            control_types   = [];
            for i=1:length(obj.components)
                if isa(obj.components{i}, 'AxialCompressor')
                    no_of_controls = no_of_controls + 2;
                    control_types{length(control_types)+1} = [obj.components{i}.name ' speed control'];
                    control_types{length(control_types)+1} = [obj.components{i}.name ' beta control'];
                elseif isa(obj.components{i}, 'Fan')
                    no_of_controls = no_of_controls + 1;
                    control_types{length(control_types)+1} = [obj.components{i}.name ' bypass ratio control'];
                elseif isa(obj.components{i}, 'Combustor')
                    no_of_controls = no_of_controls + 1;
                    control_types{length(control_types)+1} = [obj.components{i}.name ' outflow temperature control'];
                elseif isa(obj.components{i}, 'AxialTurbine')
                    no_of_controls = no_of_controls + 1;
                    control_types{length(control_types)+1} = [obj.components{i}.name ' beta control'];
                end
            end
        end
        

    end
    methods (Static)
        %% Create default GE90 engine options structure
        function defaultGE90options = createGE90options()
            %% General settings
            options.name            = 'GE90';
            options.Mach            = 0.85;     % [-] Cruise Mach number. Source: GE90 - An Introduction
            options.altitude        = 10668;    % [m] Cruise altitude. Source: GE90 - An Introduction
            %% Inlet settings
            options.inlet.name      = 'Intake'; % Guess
            options.inlet.diameter  = 3.124;    % [m] Intake highlight (& assumed cruise streamtube) diameter. Source: GE90 - An Introduction
            options.inlet.eta       = 0.98;     % [-] Inlet isentropic efficiency. Source: GE90 - An Introduction
            options.inlet.flow      = 1;        % Inlet acts on core flow
            options.inlet.stat_out  = 2;        % Inlet outflow station number
            options.inlet.HT_in     = 0;        % [-] Inflow hub-tip diameter ratio. Source: GE90 - An Introduction
            options.inlet.HT_out    = 0.29;     % [-] Outflow hub-tip diameter ratio. Source: GE90 - An Introduction
            %% Fan settings
            options.fan.name        = 'Fan';    % Guess
            options.fan.flow        = 1;        % Fan core flow identifier
            options.fan.flow_bp     = 2;        % Fan bypass flow identifier
            options.fan.shaft       = 2;        % Low-speed shaft identifier
            options.fan.stat_in     = 2;        % Fan inflow station number
            options.fan.stat_out    = 21;       % Fan core outflow station number
            options.fan.stat_out_bp = 13;       % Fan bypass outflow station number
            options.fan.PRC         = 1.65;     % [-] Fan core pressure ratio. Source: GE90 - An Introduction
            options.fan.PRD         = 1.65;     % [-] Fan bypass pressure ratio. Source: GE90 - An Introduction
            options.fan.BPR         = 8.1;      % [-] Fan bypass ratio. Source: GE90 - An Introduction
            options.fan.eta         = 0.93;     % [-] Fan polytropic efficiency. Source: GE90 - An Introduction
            options.fan.material    = 'titanium'; % Guess
            options.fan.dimrel      = 'tip';    % Controlled dimension 
%             options.fan.dimrel_fac  = 1.01;     % [-] Controlled dimension factor over fan. Source: GE90 - An Introduction (measured from figure)
            options.fan.dimrel_fac  = 1;     % [-] Controlled dimension factor over fan. Assumption
            %% LPC settings
            options.compressor(1).name      = 'LPC';    % Guess
            options.compressor(1).flow      = 1;        % LPC flow identifier
            options.compressor(1).stat_in   = 21;       % LPC inflow station number
            options.compressor(1).stat_out  = 25;       % LPC outflow station number
            options.compressor(1).shaft     = 2;        % LPC shaft identifier
            options.compressor(1).eta       = 0.910;    % [-] LPC polytropic efficiency. Source: GE90 - An Introduction
            options.compressor(1).PR        = 1.14;     % [-] LPC pressure ratio. Source: GE90 - An Introduction
            options.compressor(1).material  = 'steel';  % Guess
            %% HPC settings
            options.compressor(2).name      = 'HPC';    % Guess
            options.compressor(2).flow      = 1;        % HPC flow identifier
            options.compressor(2).stat_in   = 25;       % HPC inflow station number
            options.compressor(2).stat_out  = 3;        % HPC outflow station number
            options.compressor(2).shaft     = 1;        % HPC shaft identifier
            options.compressor(2).eta       = 0.910;    % [-] HPC polytropic efficiency. Source: GE90 - An Introduction
            options.compressor(2).PR        = 21.5;     % [-] HPC pressure ratio. Source: GE90 - An Introduction
%             options.compressor(2).PR        = 3.75;     % [-] HPC pressure ratio. Source: turbofanSP.pdf
%             options.compressor(2).V_ax_out  = 50;       % [m/s] Guess
            options.compressor(2).material  = 'steel';  % Guess
            % options.compressor(2).Nstages   = 10;       % [-] Number of HPC stages
            % options.compressor(2).dimrel    = 'tip';    % Controlled dimension
            % options.compressor(2).dimrel_fac= 0.9;      % [-] Controlled dimension factor over HPC. Source: GE90 - An Introduction (measured from figure)
            options.compressor(2).alpha_out = 0;        % [rad] Set outflow angle to 0 (to ensure axial combustor inflow)
            %% Combustor settings
            options.combustor.name      = 'Combustor';  % Guess
            options.combustor.flow      = 1;            % Combustor flow identifier
            options.combustor.stat_in   = 3;            % Combustor inflow station number
            options.combustor.stat_out  = 4;            % Combustor outflow station number
            options.combustor.tt_out    = 1380;         % [K] Combustor cruise outflow total temperature. Source: GE90 - An Introduction
            options.combustor.eta       = 0.99;         % [-] Combustion efficiency
            options.combustor.PR        = 0.95;         % [-] Combustor pressure ratio. Source: GE90 - An Introduction
            options.combustor.fueltype  = 1;            % Combustor fuel type selector: 1=Kerosene
            options.combustor.t_res     = 0.001;        % [s] Combustor residence time (assuming constant axial velocity through-flow), Guess
            %% HPT settings
            options.turbine(1).name         = 'HPT';    % Guess
            options.turbine(1).flow         = 1;        % HPT flow identifier
            options.turbine(1).stat_in      = 4;        % HPT inflow station number
            options.turbine(1).stat_out     = 45;       % HPT outflow station number
            options.turbine(1).shaft        = 1;        % HPT shaft identifier
            options.turbine(1).eta          = 0.930;    % [-] HPT polytropic efficiency. Source: GE90 - An Introduction
            options.turbine(1).V_ax_out     = 100;      % [m/s] HPT outflow axial velocity. Guess
%             options.turbine(1).Nstages      = 2;        % [-] HPT number of stages
            % options.turbine(1).dimrel       = 'tip';    % Controlled dimension
            % options.turbine(1).dimrel_fac   = 1.3;      % [-] Controlled dimension factor over HPT. Source: GE90 - An Introduction (measured from figure)
            %% LPT settings
            options.turbine(2).name         = 'LPT';    % Guess
            options.turbine(2).flow         = 1;        % LPT flow identifier
            options.turbine(2).stat_in      = 45;       % LPT inflow station number
            options.turbine(2).stat_out     = 5;        % LPT outflow station number
            options.turbine(2).shaft        = 2;        % LPT shaft identifier
            options.turbine(2).eta          = 0.930;    % [-] LPT polytropic efficiency. Source: GE90 - An Introduction
            options.turbine(2).V_ax_out     = 150;      % [m/s] LPT outflow axial velocity. Guess
%             options.turbine(2).Nstages      = 6;        % [-] LPT number of stages
            % options.turbine(2).dimrel       = 'tip';    % Controlled dimension
            % options.turbine(2).dimrel_fac   = 1.4;      % [-] Controlled dimension factor over HPT. Source: GE90 - An Introduction (measured from figure)
            options.turbine(2).alpha_out    = 0;        % [rad] Outflow angle
            %% Core duct settings
            options.duct(1).name    = 'Core duct';  % Guess
            options.duct(1).flow    = 1;            % Core duct flow identifier
            options.duct(1).PR      = 1;            % [-] Duct pressure ratio
            options.duct(1).stat_in = 5;            % Duct inflow station number
            options.duct(1).stat_out= 7;            % Duct outflow station number
            %% Hot nozzle settings
            options.nozzle(1).name      = 'Core nozzle';    % Guess
            options.nozzle(1).eta       = 0.95;             % [-] Nozzle isentropic efficiency. Source: GE90 - An Introduction
            options.nozzle(1).flow      = 1;                % Nozzle flow identifier
            options.nozzle(1).stat_in   = 7;              % Nozzle inflow station number
            options.nozzle(1).stat_out  = 8;              % Nozzle outflow station number
            %% Bypass duct settings
            options.duct(2).name    = 'Bypass duct';% Guess
            options.duct(2).flow    = 2;            % Bypass duct flow identifier
            options.duct(2).PR      = 1;            % [-] Duct pressure ratio
            options.duct(2).stat_in = 13;           % Duct inflow station number
            options.duct(2).stat_out= 17;           % Duct outflow station number
            %% Bypass nozzle settings
            options.nozzle(2).name      = 'Bypass nozzle';  % Guess
            options.nozzle(2).eta       = 0.95;             % [-] Nozzle isentropic efficiency. Source: GE90 - An Introduction
            options.nozzle(2).flow      = 2;                % Nozzle flow identifier
            options.nozzle(2).stat_in   = 17;             % Nozzle inflow station number
            options.nozzle(2).stat_out  = 18;             % Nozzle outflow station number
            %% Core flow settings
            options.flow(1).name        = 'Core flow';      % Guess
            options.flow(1).flow        = 1;                % Core flow identifier
            options.flow(1).Mach        = options.Mach;     % [-] Free-stream cruise Mach number
            options.flow(1).altitude    = options.altitude; % [-] Free-stream cruise altitude
            options.flow(1).hasAmbient  = true;             % Core flow should contain a station describing ambient conditions
            %% Bypass flow settings
            options.flow(2).name    = 'Bypass flow';    % Guess
            options.flow(2).flow    = 2;                % Bypass flow identifier
            %% Bleed flow settings
            options.flow(3).name    = 'Bleed air flow'; % Guess
            options.flow(3).flow    = 99;               % Bleed air flow identifier (should always be 99!)
            %% High-speed shaft settings
            options.shaft(1).name           = 'High-speed shaft';       % Guess
            options.shaft(1).shaft          = 1;                        % High-speed shaft identifier
            options.shaft(1).eta            = 0.99;                     % [-] Shaft mechanical efficiency. Source: GE90 - An Introduction
            options.shaft(1).spacing        = convlength(0.2,'in','m'); % [m] Spacing between shafts. Source: Onat & Klees, 1979
            options.shaft(1).innermost      = false;                    % High-speed shaft is outer shaft
            %% Low-speed shaft settings
            options.shaft(2).name           = 'Low-speed shaft';        % Guess
            options.shaft(2).shaft          = 2;                        % Low-speed shaft identifier
            options.shaft(2).eta            = 0.99;                     % [-] Shaft mechanical efficiency. Source: GE90 - An Introduction
            options.shaft(2).spacing        = convlength(0.2,'in','m'); % [m] Spacing between shafts. Source: Onat & Klees, 1979
            options.shaft(2).innermost      = true;                     % Low-speed shaft is innermost shaft
            options.shaft(2).radius_ratio   = 0.75;                     % Ratio between inner and outer diameter. Guess
            %% Fan frame settings
            options.frame(1).name       = 'Fan frame';  % Guess
            options.frame(1).type       = 'SBF';        % Fan frame is a single-bearing frame
            options.frame(1).flow       = 1;            % Selected station is a core flow station
            options.frame(1).station    = 21;           % Frame is positioned at fan core outflow
            %% Inter-compressor frame settings
            options.frame(2).name       = 'Inter-compressor frame'; % Guess
            options.frame(2).type       = 'IF';                     % Inter-compressor frame is an intermediate/burner frame
            options.frame(2).flow       = 1;                        % Selected station is a core flow station
            options.frame(2).station    = 25;                       % Frame is positioned between LPC and HPC
            %% Burner frame settings
            options.frame(3).name       = 'Burner frame';   % Guess
            options.frame(3).type       = 'IF';             % Burner frame is an intermediate/burner frame
            options.frame(3).flow       = 1;                % Selected station is a core flow station
            options.frame(3).station    = 3;                % Frame is positioned at burner inlet
            %% Turbine outflow frame settings
            options.frame(4).name       = 'Turbine outflow frame';  % Guess
            options.frame(4).type       = 'TF';                     % Turbine outflow frame is a turbine frame
            options.frame(4).flow       = 1;                        % Selected station is a core flow station
            options.frame(4).station    = 5;                        % Frame is positioned at LPT outflow
            
            defaultGE90options = options;
        end
        
        %% Create default CFM56 engine options structure
        function defaultCFM56options = createCFM56options()
            %% General settings
            options.name            = 'CFM56';
            options.Mach            = 0.8;     % [-] Cruise Mach number. Source: turbofanSP.pdf
            options.altitude        = 10668;    % [m] Cruise altitude. Source: turbofanSP.pdf
            %% Inlet settings
            options.inlet.name      = 'Intake'; % Guess
            options.inlet.diameter  = 1.520;    % [m] Intake highlight (& assumed cruise streamtube) diameter. Source: 
            options.inlet.flow      = 1;        % Inlet acts on core flow
            options.inlet.stat_out  = 2;        % Inlet outflow station number
            options.inlet.HT_in     = 0;        % [-] Inflow hub-tip diameter ratio. Source: GE90 - An Introduction
            options.inlet.HT_out    = 0.29;     % [-] Outflow hub-tip diameter ratio. Source: GE90 - An Introduction
            %% Fan settings
            options.fan.name        = 'Fan';    % Guess
            options.fan.flow        = 1;        % Fan core flow identifier
            options.fan.flow_bp     = 2;        % Fan bypass flow identifier
            options.fan.shaft       = 2;        % Low-speed shaft identifier
            options.fan.stat_in     = 2;        % Fan inflow station number
            options.fan.stat_out    = 21;       % Fan core outflow station number
            options.fan.stat_out_bp = 13;       % Fan bypass outflow station number
            options.fan.PRC         = 1.685;    % [-] Fan core pressure ratio. Source: turbofanSP.pdf
            options.fan.PRD         = 1.685;    % [-] Fan bypass pressure ratio. Source: turbofanSP.pdf
            options.fan.BPR         = 5.0;      % [-] Fan bypass ratio. Source: Thesis Rodriguez Martins
            options.fan.eta         = 0.90;     % [-] Fan polytropic efficiency. Source: turbofanSP.pdf
            options.fan.material    = 'titanium'; % Guess
            options.fan.dimrel      = 'tip';    % Controlled dimension 
            options.fan.dimrel_fac  = 1;     % [-] Controlled dimension factor over fan. Assumption
            %% LPC settings
            options.compressor(1).name      = 'LPC';    % Guess
            options.compressor(1).flow      = 1;        % LPC flow identifier
            options.compressor(1).stat_in   = 21;       % LPC inflow station number
            options.compressor(1).stat_out  = 25;       % LPC outflow station number
            options.compressor(1).shaft     = 2;        % LPC shaft identifier
            options.compressor(1).eta       = 0.931;    % [-] LPC polytropic efficiency. Source: turbofanSP.pdf
            options.compressor(1).PR        = 1.935;     % [-] LPC pressure ratio. Source: turbofanSP.pdf
            options.compressor(1).material  = 'steel';  % Guess
            %% HPC settings
            options.compressor(2).name      = 'HPC';    % Guess
            options.compressor(2).flow      = 1;        % HPC flow identifier
            options.compressor(2).stat_in   = 25;       % HPC inflow station number
            options.compressor(2).stat_out  = 3;        % HPC outflow station number
            options.compressor(2).shaft     = 1;        % HPC shaft identifier
            options.compressor(2).eta       = 0.903;    % [-] HPC polytropic efficiency. Source: turbofanSP.pdf
            options.compressor(2).PR        = 9.369;    % [-] HPC pressure ratio. Source: turbofanSP.pdf
            options.compressor(2).material  = 'steel';  % Guess
            options.compressor(2).alpha_out = 0;        % [rad] Set outflow angle to 0 (to ensure axial combustor inflow)
            %% Combustor settings
            options.combustor.name      = 'Combustor';  % Guess
            options.combustor.flow      = 1;            % Combustor flow identifier
            options.combustor.stat_in   = 3;            % Combustor inflow station number
            options.combustor.stat_out  = 4;            % Combustor outflow station number
            options.combustor.tt_out    = 1578;         % [K] Combustor cruise outflow total temperature. Source: Rodriguez Martins
            options.combustor.eta       = 0.9827;       % [-] Combustion efficiency
            options.combustor.PR        = 0.94;         % [-] Combustor pressure ratio. Source: turbofanSP.pdf
            options.combustor.fueltype  = 1;            % Combustor fuel type selector: 1=Kerosene
            options.combustor.t_res     = 0.001;        % [s] Combustor residence time (assuming constant axial velocity through-flow), Guess
            %% HPT settings
            options.turbine(1).name         = 'HPT';    % Guess
            options.turbine(1).flow         = 1;        % HPT flow identifier
            options.turbine(1).stat_in      = 4;        % HPT inflow station number
            options.turbine(1).stat_out     = 45;       % HPT outflow station number
            options.turbine(1).shaft        = 1;        % HPT shaft identifier
            options.turbine(1).eta          = 0.903;    % [-] HPT polytropic efficiency. Source: turbofanSP.pdf
%             options.turbine(1).V_ax_out     = 100;      % [m/s] HPT outflow axial velocity. Guess
%             options.turbine(1).Nstages      = 2;        % [-] HPT number of stages
            %% LPT settings
            options.turbine(2).name         = 'LPT';    % Guess
            options.turbine(2).flow         = 1;        % LPT flow identifier
            options.turbine(2).stat_in      = 45;       % LPT inflow station number
            options.turbine(2).stat_out     = 5;        % LPT outflow station number
            options.turbine(2).shaft        = 2;        % LPT shaft identifier
            options.turbine(2).eta          = 0.8851;    % [-] LPT polytropic efficiency. Source: turbofanSP.pdf
%             options.turbine(2).V_ax_out     = 150;      % [m/s] LPT outflow axial velocity. Guess
%             options.turbine(2).Nstages      = 6;        % [-] LPT number of stages
            options.turbine(2).alpha_out    = 0;        % [rad] Outflow angle
            %% Core duct settings
            options.duct(1).name    = 'Core duct';  % Guess
            options.duct(1).flow    = 1;            % Core duct flow identifier
            options.duct(1).PR      = 1;            % [-] Duct pressure ratio
            options.duct(1).stat_in = 5;            % Duct inflow station number
            options.duct(1).stat_out= 7;            % Duct outflow station number
            %% Hot nozzle settings
            options.nozzle(1).name      = 'Core nozzle';    % Guess
            options.nozzle(1).eta       = 0.95;             % [-] Nozzle isentropic efficiency. Source: GE90 - An Introduction
            options.nozzle(1).flow      = 1;                % Nozzle flow identifier
            options.nozzle(1).stat_in   = 7;              % Nozzle inflow station number
            options.nozzle(1).stat_out  = 8;              % Nozzle outflow station number
            %% Bypass duct settings
            options.duct(2).name    = 'Bypass duct';% Guess
            options.duct(2).flow    = 2;            % Bypass duct flow identifier
            options.duct(2).PR      = 1;            % [-] Duct pressure ratio
            options.duct(2).stat_in = 13;           % Duct inflow station number
            options.duct(2).stat_out= 17;           % Duct outflow station number
            %% Bypass nozzle settings
            options.nozzle(2).name      = 'Bypass nozzle';  % Guess
            options.nozzle(2).eta       = 0.95;             % [-] Nozzle isentropic efficiency. Source: GE90 - An Introduction
            options.nozzle(2).flow      = 2;                % Nozzle flow identifier
            options.nozzle(2).stat_in   = 17;             % Nozzle inflow station number
            options.nozzle(2).stat_out  = 18;             % Nozzle outflow station number
            %% Core flow settings
            options.flow(1).name        = 'Core flow';      % Guess
            options.flow(1).flow        = 1;                % Core flow identifier
            options.flow(1).Mach        = options.Mach;     % [-] Free-stream cruise Mach number
            options.flow(1).altitude    = options.altitude; % [-] Free-stream cruise altitude
            options.flow(1).hasAmbient  = true;             % Core flow should contain a station describing ambient conditions
            %% Bypass flow settings
            options.flow(2).name    = 'Bypass flow';    % Guess
            options.flow(2).flow    = 2;                % Bypass flow identifier
            %% Bleed flow settings
            options.flow(3).name    = 'Bleed air flow'; % Guess
            options.flow(3).flow    = 99;               % Bleed air flow identifier (should always be 99!)
            %% High-speed shaft settings
            options.shaft(1).name           = 'High-speed shaft';       % Guess
            options.shaft(1).shaft          = 1;                        % High-speed shaft identifier
            options.shaft(1).eta            = 0.99;                     % [-] Shaft mechanical efficiency. Source: GE90 - An Introduction
            options.shaft(1).spacing        = convlength(0.2,'in','m'); % [m] Spacing between shafts. Source: Onat & Klees, 1979
            options.shaft(1).innermost      = false;                    % High-speed shaft is outer shaft
            %% Low-speed shaft settings
            options.shaft(2).name           = 'Low-speed shaft';        % Guess
            options.shaft(2).shaft          = 2;                        % Low-speed shaft identifier
            options.shaft(2).eta            = 0.99;                     % [-] Shaft mechanical efficiency. Source: GE90 - An Introduction
            options.shaft(2).spacing        = convlength(0.2,'in','m'); % [m] Spacing between shafts. Source: Onat & Klees, 1979
            options.shaft(2).innermost      = true;                     % Low-speed shaft is innermost shaft
            options.shaft(2).radius_ratio   = 0.75;                     % Ratio between inner and outer diameter. Guess
            %% Fan frame settings
            options.frame(1).name       = 'Fan frame';  % Guess
            options.frame(1).type       = 'SBF';        % Fan frame is a single-bearing frame
            options.frame(1).flow       = 1;            % Selected station is a core flow station
            options.frame(1).station    = 21;           % Frame is positioned at fan core outflow
            %% Turbine outflow frame settings
            options.frame(2).name       = 'Turbine outflow frame';  % Guess
            options.frame(2).type       = 'TF';                     % Turbine outflow frame is a turbine frame
            options.frame(2).flow       = 1;                        % Selected station is a core flow station
            options.frame(2).station    = 5;                        % Frame is positioned at LPT outflow
            
            defaultCFM56options = options;
        end
    end
    
end
            





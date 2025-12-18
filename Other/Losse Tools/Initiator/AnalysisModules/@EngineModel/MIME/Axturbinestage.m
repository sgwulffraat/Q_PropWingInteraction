classdef Axturbinestage < Aerocomponent
    %% Axturbinestage
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-03-15
    % halbemulder@gmail.com
    %-----------------------
    % 2017-07-08 - Changed convergence to Newton-Raphson
    % 2017-04-10 - Continued adding debug print-to-pdf loops
    % 2017-03-15 - Update due to talk with dr. Pini on 2017-03-06
    % 2017-03-02 - Documented (?) version
    properties
        RPM                 = 100000;    % Component RPM (possibly obselete if available from Shaft?)
        rpm_lim;    % Upper RPM limit
        power;  % Component power production
        diameter_inflow_i   = 0.95;  % inflow inner diameter
        diameter_inflow_o   = 1.05;  % inflow outer diameter
        diameter_outflow_i  = 1.1;     % outflow inner diameter
        diameter_outflow_o  = 1.4;     % outflow outer diameter
        HT_ratio;   % hub-to-tip ratio for stage  
        solidity_s;
        solidity_r;
        Nbladestat;
        Nbladerot;
        Shaft;
        disctype='turb';
        V; % AXIAL outflow velocity
        alpha_in_s  = 0;
        alpha_out_s;
        alpha_in_r;
        alpha_out_r;
        beta_in_r;
        beta_out_r;
        AR          = 3; % Aspect ratio, defaulting to 3 if not set
        rotordisk;
        rotorblade;
        statorblade;
        K;  % Rotor blade volume factor (0.195 for turbine blades)
        K_s; % Stator blade volume factor
        TR          = 0.55; % Blade taper ratio, defaults to 0.55 (based on GTT ed 6, pg346, 1/4<0.55^2<1/3) 
        sigma_bp;
        station_in_ident;
        station_out_ident;
        mdot_bleed_s;
        mdot_bleed_r;
        T_blade_max = 1200;
        efficiency;
        matdensity  = 8050; % Material density in kg/m^3 N.B. currently hardcoded steel density (8050) of dubious source.
        M_crit      = 0.75;     % Critical Mach number relative to rotor (source: GTT pg 327)
        Lambda = 0.5;           % Degree of reaction, defaults to 0.5
        p_max;                  % [Pa] maximum total pressure within component
        duct_in=[];             % Container for possible inflow diameter correction duct
        phi_min=0.4;            % [-] Minimum flow coefficient (source: Turbomachinery slides 2016-2017 L7S4)
        phi_max=1.2;            % [-] Maximum flow coefficient (source: Turbomachinery slides 2016-2017 L7S4)
        max_slope=deg2rad(30);  % [-] Maximum allowable slope of mean radius line
        alpha_out_req=[];       % [rad] Required outflow angle
        lambda=[];              % [-] Work coefficient
        firststage=false;       % [-] Boolean indication whether or not the stage is the first of the turbine. (req'd for setting stator exit Mach number)
        M2_choked=1.1;          % [-] Default value for stator exit Mach number if this is the first stage (and nozzle should therefore be choked)
        M2_unchoked=0.8;        % [-] Default value for stator exit Mach number if this is not the first stage (and nozzle should therefore be unchoked)
        r_m_in_req=[];          % [m] Required inflow mean diameter
        D_shaft = [];
    end
    
    methods
        function obj = Axturbinestage(name, Flow, Shaft, station_in_ident, station_out_ident, efficiency)
            obj@Aerocomponent(name,Flow);
            obj.Shaft = Shaft;
            obj.station_in_ident = station_in_ident;
            obj.station_out_ident = station_out_ident;
            obj.efficiency = efficiency;
            
            obj.material = 'steel'; % Assumption from Pera et al. and Onat & Klees

            
            %% Call the buildstage() method
            obj=buildstage(obj);
        end
        
        function obj = buildstage(obj)
            %% Determine K based on stage type
            obj.K=0.195;    % WATE
            obj.K_s=0.144;    % source: OnatKlees1979 pg 27
            
            
            obj=buildblades(obj);
            
            %% Estimate stator solidity and Blade number
            if ~isempty(obj.V) && ~isempty(obj.alpha_out_s) && ~isempty(obj.alpha_in_s)
                v_avg_s         = 0.5 * (obj.V / cos(obj.alpha_out_s) + obj.V / cos(obj.alpha_in_s));
                delta_v_s       = 0.5 * (obj.V / cos(obj.alpha_out_s) - obj.V / cos(obj.alpha_in_s))/v_avg_s;
                obj.solidity_s  = (2*delta_v_s)/(tan(obj.alpha_out_s) - tan(obj.alpha_in_s)); % Source: AE4206 turbomachinery L6S11 2016-2017
            else
%                 disp(['Solidity of ' obj.name ' stator not calculated correctly due to lack of angle information.'])
                obj.solidity_s = 1;
            end
            obj.Nbladestat = ceil((pi() * obj.statorblade.diameter_i*obj.solidity_s/obj.statorblade.chord));
            
            %% Estimate rotor solidity and Blade number
            if ~isempty(obj.V) && ~isempty(obj.beta_out_r) && ~isempty(obj.beta_in_r)
                v_avg_r         = 0.5 * (obj.V / cos(obj.beta_out_r) + obj.V / cos(obj.beta_in_r));
                delta_v_r       = 0.5 * (obj.V / cos(obj.beta_out_r) - obj.V / cos(obj.beta_in_r))/v_avg_r;
                obj.solidity_r  = (2*delta_v_r)/(tan(obj.beta_out_r) - tan(obj.beta_in_r));
            else
%                 disp(['Solidity of ' obj.name ' rotor not calculated correctly due to lack of angle information.'])
                obj.solidity_r = 1;
            end
            obj.Nbladerot = ceil(pi() * obj.rotorblade.diameter_i*obj.solidity_r/obj.rotorblade.chord);
            
            %% Calculate rotor HT-ratio
            obj.HT_ratio = obj.diameter_outflow_i/obj.diameter_outflow_o;
            
            
            %% Calculate Blade pull stress
            tipspeed = (obj.RPM/(60))*0.5*(obj.diameter_inflow_o+obj.diameter_outflow_o); % N.B. Not actual tip speed, missing a factor 2*pi, value according to Onat & Klees 1979
            obj.sigma_bp    = obj.Nbladerot * obj.rotorblade.mass * (0.5*mean([obj.rotorblade.diameter_i, obj.rotorblade.diameter_o]))*(2*pi()*obj.RPM/60)^2/(pi()*obj.rotorblade.diameter_i*obj.rotorblade.chord); % Lolis (2014) Eq. 3.58 
            %% Create disc
            obj.rotordisk = Disk([obj.name ' rotor disk'], obj.Shaft, obj.disctype, obj.RPM, obj.sigma_bp, obj.rotorblade.diameter_i, obj.material); % Use same material as blades
        end
        
        function obj = buildblades(obj)
            %% Determine diameters (assuming linear change in diameter)
            if isempty(obj.statorblade) || isempty(obj.rotorblade) || isempty(obj.statorblade.length) || isempty(obj.rotorblade.length)
                diameter_avg_i=0.5*(obj.diameter_inflow_i + obj.diameter_outflow_i);
                diameter_avg_o=0.5*(obj.diameter_inflow_o + obj.diameter_outflow_o);
            else
                diameter_avg_i=(obj.statorblade.length * obj.diameter_inflow_i + obj.rotorblade.length * obj.diameter_outflow_i)/(obj.statorblade.length + obj.rotorblade.length);
                diameter_avg_o=(obj.statorblade.length * obj.diameter_inflow_o + obj.rotorblade.length * obj.diameter_outflow_o)/(obj.statorblade.length + obj.rotorblade.length);
            end
            diameter_stat_i=0.5*(obj.diameter_inflow_i + diameter_avg_i);
            diameter_stat_o=0.5*(obj.diameter_inflow_o + diameter_avg_o);
            diameter_rot_i=0.5*(obj.diameter_outflow_i + diameter_avg_i);
            diameter_rot_o=0.5*(obj.diameter_outflow_o + diameter_avg_o);


            %% Create stator Blade
            obj.statorblade = Blade([obj.name ' stator blade'], diameter_stat_i , diameter_stat_o, (0.83*obj.AR), obj.K_s, obj.material); % stator AR =0.83*rotor AR (Onat Klees 1979, p27)
            
            %% Create rotor Blade
            obj.rotorblade = Blade([obj.name ' rotor blade'], diameter_rot_i , diameter_rot_o, obj.AR, obj.K, obj.material);
            
            %% Set blade cooled properties
            if isempty(obj.mdot_bleed_s) || obj.mdot_bleed_s==0
                obj.statorblade.cooled = false;
            else
                obj.statorblade.cooled = true;
            end
            if isempty(obj.mdot_bleed_r) || obj.mdot_bleed_r==0
                obj.rotorblade.cooled = false;
            else
                obj.rotorblade.cooled = true;
            end
            
            %% Calculate stage length
            obj.length =  obj.statorblade.length + obj.rotorblade.length;
            
            
        end
        
        function mymass = getmass(obj)
            %% Calculate masses of individual components
            getmass(obj.statorblade);
            getmass(obj.rotorblade);
            getmass(obj.rotordisk);
            
            %% Material properties
            t_switch = 0.05; %[m] Maximum material thickness before switching to kevlar reinforcement is 5cm (guesstimate)
            E_mod_kev = 124*10^9; %[Pa] Kevlar Young's modulus (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
            sigma_kev = 3.6*10^9; %[Pa] Kevlar yield strength (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
            rho_kev = 1044; %[kg/m^3] Kevlar density (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
            t_min = 0.001; %[m] Minimum material thickness (guesstimate)
           
            m_couplinghardware   = 0.75 * pi()*obj.rotorblade.diameter_i * convlength(0.075, 'in', 'm') * obj.length * obj.matdensity; % Source: Onat & Klees 1979, Eq. 8
            
            %% Determine thickness for pressure criterion
            if isempty(obj.sigma_yield)
                getdensity(obj);
            end
            t_pres_comp = obj.p_max * max([obj.diameter_inflow_o, obj.diameter_outflow_o]) /(2 * obj.sigma_yield);
            if t_pres_comp < t_min
                t_pres = t_min;
            else
                t_pres = t_pres_comp;
            end


            %% Determine thickness for blade containment criterion (blade containment must be ensured for both fan, compressor and turbine blades acc to CS/E.810)
            E_kin = 0.5 * obj.rotorblade.mass * (mean([obj.rotorblade.diameter_i, obj.rotorblade.diameter_o]) * pi() * obj.RPM/60)^2; % assuming blade kinetic energy given by 1/2*m*V^2, with V the mean rotor blade rotational velocity
            t_cont_mat = (0.4 * E_kin * obj.E_mod)/((obj.sigma_yield)^2 * obj.rotorblade.h_blade * obj.rotorblade.chord); % Lolis et al Eq. 3.83, cited as coming from S. Bretschneider, F. Rothe, M.G. Rose, and S. Staudacher. Compressor casing preliminary design based on features. In Proceedings of ASME Turbo Expo, volume 5, pages 1{9. ASME, 2008.

            if t_cont_mat >= t_pres %% if containment thickness exceeds pressure thickness
                if t_cont_mat > t_switch %% if containment thickness for set material exceeds the threshold thickness
                    t_used = 'kevlar'; % Assume kevlar reinforcement lining (source: Lolis2014 sec 3.3.6.4)
                    t_cont_kev = (0.4 * E_kin * E_mod_kev)/((sigma_kev)^2 * obj.rotorblade.h_blade * obj.rotorblade.chord); % Lolis et al Eq. 3.83, cited as coming from S. Bretschneider, F. Rothe, M.G. Rose, and S. Staudacher. Compressor casing preliminary design based on features. In Proceedings of ASME Turbo Expo, volume 5, pages 1{9. ASME, 2008.
                    m_case_r = pi()*obj.diameter_inflow_o*obj.rotorblade.length*(t_pres*obj.matdensity + t_cont_kev * rho_kev); % eq. source Onat & Klees
                else
                    t_used = 'material';
                    m_case_r = pi()*obj.diameter_inflow_o*obj.rotorblade.length*t_cont_mat*obj.matdensity; % eq. source Onat & Klees
                end
            else
                t_used = 'pressure';
                m_case_r = pi()*obj.diameter_inflow_o*obj.rotorblade.length*t_pres*obj.matdensity; % eq. source Onat & Klees
            end

            m_case_s = pi()*max([obj.diameter_inflow_o, obj.diameter_outflow_o])*obj.statorblade.length*t_pres*obj.matdensity; % eq. source Onat & Klees, adapted to use blade containment criterion thickness
            m_case = m_case_s + m_case_r;
            
            
            mymass = obj.rotordisk.mass ...
                + obj.Nbladestat * obj.statorblade.mass...
                + obj.Nbladerot * obj.rotorblade.mass...
                + m_couplinghardware...
                + m_case;
            obj.mass=mymass;
            
            

            
           
            if ~isempty(obj.duct_in)
                getmass(obj.duct_in);
                obj.mass = obj.mass + obj.duct_in.mass;
                mymass = obj.mass;
            end
        end
        
        function obj = RPMset(obj, RPM)
            obj.RPM = RPM;
        end
        
        function obj = Vaxset(obj, Vax)
            obj.V = Vax;
        end
        
        function obj = lambdaset(obj, lambda)
            if ~isempty(lambda)
                obj.lambda  = lambda;
            end
        end
        
        function obj = alphaOutset(obj, alpha_out)
            obj.alpha_out_req   = alpha_out;
        end
        
        function setFirstStage(obj, firststageBool)
            if firststageBool == true || firststageBool == false
                obj.firststage  = firststageBool;
            end
        end
        
        function obj = aerocalc_Pini_phi(obj, flow_object, flow_object_bleed)
            %% Uses bisection method for convergence
            obj.rpm_lim=[];
            
            %% Find and name Component Inlet and outflow Station
            iswritten_out   = false;
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in_ident
                    station_in = flow_object.stations(i);
                elseif flow_object.stations(i).number == obj.station_out_ident
                    station_out = flow_object.stations(i);
                    iswritten_out = true;
                end
            end
            if iswritten_out == false;
                addStation(flow_object, copy(station_in));
                station_out = flow_object.stations(length(flow_object.stations));
            end
            obj.p_max   = station_in.total.p;
            %% Find and name bleed Inlet Station
            isfounds = false;
            isfoundr = false;
            station_bleed_number_s = obj.station_in_ident *100 + 1;
            station_bleed_number_r = station_bleed_number_s + 1;
            if length(flow_object_bleed.stations)>=1
                for i=1:length(flow_object_bleed.stations)
                    if flow_object_bleed.stations(i).number == station_bleed_number_s
                        station_bleed_s = flow_object_bleed.stations(i);
                        isfounds = true;
                    elseif flow_object_bleed.stations(i).number == station_bleed_number_r
                        station_bleed_r = flow_object_bleed.stations(i);
                        isfoundr = true;
                    end
                end
            end
            
            if isfounds==false
                station_bleed_s = Station(['Stator bleed airflow ' obj.name],station_bleed_number_s, [], [], 0);
                total.p = station_in.total.p; % Simply assume default value
                total.T = 273.15;
                updateTotal(station_bleed_s, total);
                updateMassFrac(station_bleed_s, [0.7547 0.2320 0.0128 0.00046 0]);   
                addStation(flow_object_bleed, station_bleed_s);
            end
            if isfoundr==false
                station_bleed_r = Station(['Rotor bleed airflow ' obj.name],station_bleed_number_r, [], [], 0);
                total.p = station_in.total.p; % Simply assume default value
                total.T = 273.15;
                updateTotal(station_bleed_r, total);
                updateMassFrac(station_bleed_r, [0.7547 0.2320 0.0128 0.00046 0]);
                addStation(flow_object_bleed, station_bleed_r);
            end
            
            %% Set bleed direction to bleed air demand
            setBleedDir(station_bleed_r, -1);
            setBleedDir(station_bleed_s, -1);
            

            %% Iterate until positive outflow hub radius is found
            greenlight_rhub = false;
            obj.r_m_in_req = [];
            r_m_override = false;
            while greenlight_rhub ~= true
                %% Set r_m
                if ~isempty(obj.r_m_in_req)
                    r_m     = obj.r_m_in_req;
                else
                    r_m     = station_in.r_mean;
                end
                
                %% Check first stage
                if obj.firststage == true && r_m_override == false
                    %% Assume M_2 is the unchoked default
                    M_2     = obj.M2_unchoked;
                    %% Calculate T_2 (ignoring cooling), a_2
                    T_2     = station_in.total.T/ (1 + (station_in.gamma - 1)/2 * M_2^2);
                    a_2     = sqrt(station_in.gamma * station_in.R * T_2);

                    %% Estimate V_ax
                    V_2     = M_2 * a_2;
%                     U_2     = 2 * pi() * station_in.r_mean * obj.RPM/60;
                    U_2     = 2 * pi() * r_m * obj.RPM/60;
                    V_ax    = sqrt(V_2^2 - U_2^2 * (1 - obj.Lambda + 0.5*obj.lambda)^2);
                    phi     = V_ax/U_2;
                    if (~isempty(imag(V_ax)) && imag(V_ax) ~= 0)
%                         phi     = mean([obj.phi_min, obj.phi_max]);
                        phi     =  obj.phi_min;
                        V_ax    = V_2 / sqrt(1 + (1 - obj.Lambda + 0.5 * obj.lambda)^2/obj.phi_min^2);
                        U_2 = V_ax/phi;
                        obj.r_m_in_req  = U_2 / (2 * pi * obj.RPM/60);
                    elseif phi < obj.phi_min
                        phi     = obj.phi_min;
                        V_ax    = V_2 / sqrt(1 + (1 - obj.Lambda + 0.5 * obj.lambda)^2/obj.phi_min^2);
                        U_2 = V_ax/phi;
                        obj.r_m_in_req  = U_2 / (2 * pi * obj.RPM/60);
                    elseif phi > obj.phi_max
                        phi     = obj.phi_max;
                        V_ax    = V_2 / sqrt(1 + (1 - obj.Lambda + 0.5 * obj.lambda)^2/obj.phi_max^2);
                        U_2 = V_ax/phi;
                        obj.r_m_in_req  = U_2 / (2 * pi * obj.RPM/60);
                    end
                else
                    if r_m_override == false
                        %% Assume V_ax constant
                        V_ax    = station_in.V;
                    end

                    %% Calculate & check U, phi
                    U_2     = 2 * pi() * r_m * obj.RPM/60;
                    phi     = V_ax/U_2;

                    if phi > obj.phi_max
                        phi = obj.phi_max;
                        U_2 = V_ax/phi;
                        obj.r_m_in_req  = U_2 / (2 * pi * obj.RPM/60);
                    elseif phi < obj.phi_min
                        phi = obj.phi_min;
                        U_2 = V_ax/phi;
                        obj.r_m_in_req  = U_2 / (2 * pi * obj.RPM/60);
                    end
                end



                %% Compute rotor velocity change
                DeltaCw     = obj.lambda * U_2;


                %% Compute whirl velocities
                if isempty(obj.alpha_out_req)
                    %% Compute velocities for assumed degree of reaction =0.5 (Parson's stage)
                    obj.Lambda  = 0.5;
                    Cw_2    = (1 - obj.Lambda + obj.lambda/2) * U_2;
                    Cw_3    = (1 - obj.Lambda - obj.lambda/2) * U_2;

                else
                    %% Compute degree of reaction, Cw2
                    Cw_3    = V_ax * tan(obj.alpha_out_req);
                    obj.Lambda  = 1 - Cw_3/U_2 - obj.lambda/2;
                    Cw_2    = (1 - obj.Lambda + obj.lambda/2) * U_2;


                    %% Check degree of reaction out of bounds
                    if obj.Lambda <0
                        %% If negative, reset to 0, calculate work coefficient and rotor inflow whirl velocity accordingly
                        obj.Lambda  = 0;
                        obj.lambda  = 2 * (1  - Cw_3/U_2 - obj.Lambda);
                        Cw_2        = (1 - obj.Lambda + obj.lambda/2) * U_2;
                    end
                end

                %% Re-compute angles, velocities
                Ww_2        = Cw_2 - U_2;
                Ww_3        = Cw_3 - U_2;
                V_2         = sqrt(V_ax^2 + Cw_2^2);
                alpha_2     = acos(V_ax/V_2);
                beta_2      = atan2(Ww_2, V_ax);
                alpha_3     = atan2(Cw_3, V_ax);
                beta_3      = atan2(Ww_3, V_ax);
                V_2_rel     = V_ax / cos(beta_2);
                V_3_rel     = V_ax / cos(beta_3);
                V_3         = V_ax / cos(alpha_3);

                %% Estimate outflow hub radius
                Tt_r1   = station_in.total.T + (U_2 * Cw_3 - U_2 * Cw_2 )/station_in.cp;     % [K] Post-rotor total temperature (Euler equation, Farokhi2014, Eq. 8.23)
                TR      = Tt_r1/station_in.total.T;
                n       = (obj.efficiency*station_in.gamma)/(station_in.gamma-1);
                PR      = TR^n;
                pt_r    = station_in.total.p * PR;
                T_out_est   = Tt_r1 - V_2^2/(2*station_in.cp);                    % [K] Post-stator static temperature
                p_out_est   = station_in.total.p * (T_out_est/Tt_r1)^(station_in.gamma/(station_in.gamma-1));  % [Pa] Post-stator static pressure
                rho_out_est = p_out_est / (station_in.R * T_out_est);
                A_out_est   = station_in.mdot / (rho_out_est * V_ax);
                if ~isempty(obj.r_m_in_req)
                    r_m = obj.r_m_in_req;
                else
                    r_m = station_in.r_mean;
                end
                t_ann_est   = A_out_est/(2 * pi() * r_m);
                if (~isempty(obj.D_shaft) && r_m - 0.5*t_ann_est< 0.5*obj.D_shaft) || (isempty(obj.D_shaft) && t_ann_est > 1.8*r_m)
                    if r_m_override == false % If this is the first correction attempt
                        greenlight_rhub = false;
                        r_m_override = true;
                        if isempty(obj.D_shaft)
                            %% Calculate mean radius for achieving HT-ratio of 0.2
                            HT_des      = 0.2;
                            r_tip_new   = sqrt(A_out_est / (pi() * (1 - HT_des^2)));
                            r_hub_new   = HT_des * r_tip_new;
                        else
                            r_hub_new   = 0.5*obj.D_shaft;
                            A_hub       = pi() * r_hub_new^2;
                            A_tot       = A_out_est + A_hub;
                            r_tip_new   = sqrt(A_tot/pi());
                        end
                        obj.r_m_in_req = mean([r_tip_new, r_hub_new]);
                    else
                        greenlight_rhub = false;
                        r_m_override = true;
                        V_ax = 1.05 * V_ax; % Slightly increase axial velocity
                        A_out_est   = station_in.mdot / (rho_out_est * V_ax);
                        if isempty(obj.D_shaft)
                            %% Calculate mean radius for achieving HT-ratio of 0.2
                            HT_des      = 0.2;
                            r_tip_new   = sqrt(A_out_est / (pi() * (1 - HT_des^2)));
                            r_hub_new   = HT_des * r_tip_new;
                        else
                            r_hub_new   = 0.5*obj.D_shaft;
                            A_hub       = pi() * r_hub_new^2;
                            A_tot       = A_out_est + A_hub;
                            r_tip_new   = sqrt(A_tot/pi());
                        end
                        obj.r_m_in_req = mean([r_tip_new, r_hub_new]);
                    end
                else
                    greenlight_rhub = true;
                end
            end
            
            

            %% Set required V_ax if necessary
            if V_ax ~= station_in.V
               V_ax_req     = V_ax;
            else
               V_ax_req     = [];
            end
            obj.V    = V_ax;

            
            %% Check whether mean-line slope over stator does not exceed limits, otherwise add duct before stator
            if obj.r_m_in_req ~= station_in.r_mean
                if isempty(obj.statorblade) || isempty(obj.statorblade.length) %|| imag(obj.statorblade.length)~=0% If there is insufficient information to determine the slope...
                    if obj.r_m_in_req > station_in.r_tip || obj.r_m_in_req < station_in.r_hub % check whether the new mean radius lies within the original inflow annulus.
                        % if not...
                        in_duct_req = true; % inflow duct is required
                    else
                        in_duct_req = false; % No inflow duct is assumed to be needed
                    end
                else % If we can estimate the slope...
                    deltar_m    = obj.r_m_in_req - station_in.r_mean;   % [m] change to mean radius
                    if imag(deltar_m) ~= 0
                        error(['Non-real mean radius change Delta r_m = ' num2str(deltar_m) ' found.']);
                    end
                    if imag(obj.statorblade.length) ~= 0
                        obj.statorblade
                        error(['Non-real statorblade length ' num2str(obj.statorblade.length) ' found.']);
                    end
                    slope_r_m   = atan2(deltar_m, obj.statorblade.length);  % [rad] Mean radius slope over the stator
                    if abs(slope_r_m)<obj.max_slope % Check whether the slope is sufficiently small to be taken up by just the stator
                        in_duct_req = false; % No inflow duct is assumed to be necessary
                    else
                        in_duct_req = true; % Inflow duct is assumed to be required
                    end
                end
            else % if the rotor mean radius is equal to the inflow station mean radius
                in_duct_req = false; % No inflow duct is required
            end

            %% Check whether a duct was previously present
            if isempty(obj.duct_in)
                duct_prev = false;
            else
                duct_prev = true;
            end

            %% Delete post-duct station when duct is no longer required
            if duct_prev == true && in_duct_req == false && isempty(V_ax_req)
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.duct_in.station_out
                        flow_object.stations(i) = [];   % Delete station
                        break
                    end
                end
            end


            %% Add inflow duct if required
            if in_duct_req == true && isempty(V_ax_req)
                %% Create inflow duct & calculate
                if obj.station_out_ident ~= 100*obj.station_in_ident+1
                    duct_outflow_nr    = 100*obj.station_in_ident+1;
                else
                    duct_outflow_nr    = 10000*obj.station_in_ident+1;
                end
                obj.duct_in     = Duct([obj.name ' inflow correction duct'], obj.Flow, obj.station_in_ident, duct_outflow_nr, 1);
                setrmout(obj.duct_in, obj.r_m_in_req);
                aerocalc(obj.duct_in, flow_object);
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == duct_outflow_nr
                        station_in_stator = flow_object.stations(i);
                    end
                end
            elseif in_duct_req == false && ~isempty(V_ax_req)
                %% Create inflow duct & calculate
                if obj.station_out_ident ~= 100*obj.station_in_ident+1
                    duct_outflow_nr    = 100*obj.station_in_ident+1;
                else
                    duct_outflow_nr    = 10000*obj.station_in_ident+1;
                end
                obj.duct_in     = Duct([obj.name ' inflow velocity correction duct'], obj.Flow, obj.station_in_ident, duct_outflow_nr, 1);
                setrmout(obj.duct_in, obj.r_m_in_req);
                setVout(obj.duct_in, V_ax_req);
                aerocalc(obj.duct_in, flow_object);
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == duct_outflow_nr
                        station_in_stator = flow_object.stations(i);
                    end
                end
            elseif in_duct_req == true && ~isempty(V_ax_req)
                %% Create inflow duct & calculate
                if obj.station_out_ident ~= 100*obj.station_in_ident+1
                    duct_outflow_nr    = 100*obj.station_in_ident+1;
                else
                    duct_outflow_nr    = 10000*obj.station_in_ident+1;
                end
                obj.duct_in     = Duct([obj.name ' inflow correction duct'], obj.Flow, obj.station_in_ident, duct_outflow_nr, 1);
                setrmout(obj.duct_in, obj.r_m_in_req);
                setVout(obj.duct_in, V_ax);
                aerocalc(obj.duct_in, flow_object);
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == duct_outflow_nr
                        station_in_stator = flow_object.stations(i);
                    end
                end
            else
                obj.duct_in         = [];
                station_in_stator   = station_in;
            end

            obj.alpha_out_r     = alpha_3;
            obj.alpha_in_r      = alpha_2;
            obj.alpha_out_s     = obj.alpha_in_r;
            obj.alpha_in_s      = atan2(station_in_stator.c_w, V_ax);

            %% Find rotor absolute in- and outflow angles, velocities
            obj.beta_in_r   = atan2(tan(obj.alpha_in_r) - (1/phi),1);     % [rad] source AE4206 Turbomachinery 2016-2017 L5S28
            obj.beta_out_r  = atan2(tan(obj.alpha_out_r) - (1/phi),1);    % [rad] source AE4206 Turbomachinery 2016-2017 L5S28
            V_2     = V_ax / cos(obj.alpha_in_r);  % [m/s] Absolute rotor inflow velocity
            V_3     = V_ax / cos(obj.alpha_out_r); % [m/s] Absolute rotor outflow velocity
            W_2     = V_ax / cos(obj.beta_in_r);   % [m/s] Relative rotor inflow velocity
            W_3     = V_ax / cos(obj.beta_out_r);  % [m/s] Relative rotor outflow velocity
            Vw_2    = V_ax * tan(obj.alpha_in_r);  % [m/s] Absolute rotor inflow whirl velocity
            Vw_3    = V_ax * tan(obj.alpha_out_r); % [m/s] Absolute rotor outflow whirl velocity
            Ww_2    = V_ax * tan(obj.beta_in_r);   % [m/s] Relative rotor inflow whirl velocity
            Ww_3    = V_ax * tan(obj.beta_out_r);  % [m/s] Relative rotor outflow whirl velocity



            %% Calculate post-stator properties
            [Tt_s, MassFrac_s, mdot_s] = flowMix(station_in_stator.mdot, station_bleed_s.mdot, station_in_stator.total.T, station_bleed_s.total.T, station_in_stator.MassFrac, station_bleed_s.MassFrac); % Determine post-cooling total properties
            pt_s    = station_in_stator.total.p;
            gasprop = getGasProp(Tt_s, MassFrac_s);
            cp_s    = gasprop(1);
            gamma_s = gasprop(2);
            R_s     = gasprop(3);
            T_s     = Tt_s - V_2^2/(2*cp_s);                    % [K] Post-stator static temperature
            p_s     = pt_s * (T_s/Tt_s)^(gamma_s/(gamma_s-1));  % [Pa] Post-stator static pressure
            rho_s   = p_s/(R_s*T_s);                            % [kg/m^3] Post-stator static density
            A_s     = mdot_s / (rho_s * V_ax);                 % [m^2] Post-stator annulus area
            r_h_s   = station_in_stator.r_hub;                 % [m] Post-stator hub radius
            r_t_s   = station_in_stator.r_tip;                 % [m] Post-stator tip radius
            M_s     = V_2/(sqrt(gamma_s * R_s * T_s));           % [-] Post-stator (absolute) Mach number
            
            
            %% Calculate stator bleed requirements
            turbineNumber   = 1;    % [-] Setting for coolingFlow2, has no discernable effect in code
            if station_in_stator.total.T > obj.T_blade_max % If temperature is too high
                
                stator_cool_mdot = coolingFlow2(station_in_stator.mdot, station_in_stator.total.T, station_in_stator.cp, station_bleed_s.total.T, 1, turbineNumber, obj.T_blade_max);
                if stator_cool_mdot > 0.1*station_in.mdot
                    station_in_stator.mdot
                    station_in_stator.total.T
                    station_in_stator.cp
                    station_bleed_s.total.T
                    obj.T_blade_max
                    stator_cool_mdot
                    warning(['Coolant flow requirement exceeds 10% of the inflow massflow rate. Continue?']);
                    pause
                end
            else
                stator_cool_mdot = 0;
            end
            obj.mdot_bleed_s = stator_cool_mdot;
            updatemdot(station_bleed_s, obj.mdot_bleed_s);
            total   = station_bleed_s.total;
            total.p = pt_s;
            updateTotal(station_bleed_s, total);
            
            %% Calculate stator blade
            zweifel             = 1;                                        % [-] Assume Zweifel coefficient as 1
            Re_throat           = 1*10^5;                                   % [-] Assume throat Reynolds number (should lie between 10^5 and 10^6 according to Farokhi Eq. 10.97)
            mu_0                = 1.7894*10^(-5);                           % Reference viscosity for air according to VosFarokhi2015
            T_0                 = 288.16;                                   % Reference temperature for air according to VosFarokhi2015
            S                   = 110;                                      % Sutherland's constant (air) according to VosFarokhi2015
            mu_throat_s         = mu_0 * (T_s/T_0)^(3/2) *(T_0+S)/(T_s + S); %Sutherland's equation according to VosFarokhi
            nu_throat_s         = mu_throat_s/rho_s;                        % [m^2/s] Kinematic viscosity at cruise altitude
            if isempty(obj.statorblade)
                obj.statorblade = Blade([obj.name ' stator blade'], 2*r_h_s , 2*r_t_s, (0.83*obj.AR), obj.K_s, obj.material); % stator AR =0.83*rotor AR (Onat Klees 1979, p27)
            end
            if isempty(obj.mdot_bleed_s) || obj.mdot_bleed_s==0
                obj.statorblade.cooled = false;
            else
                obj.statorblade.cooled = true;
            end
            obj.solidity_s = aerocalc_turb_Farokhi(obj.statorblade, (station_in_stator.r_tip - station_in_stator.r_hub), station_in_stator.r_mean, Re_throat, nu_throat_s, M_s, gamma_s, V_2, obj.alpha_in_s, obj.alpha_out_s, zweifel);
            obj.Nbladestat = ceil((pi() * mean([obj.statorblade.diameter_i, obj.statorblade.diameter_o])*obj.solidity_s/obj.statorblade.chord));
            
            
            %% Calculate post-rotor properties
            Tt_r1   = Tt_s + (U_2 * Vw_3 - U_2 * Vw_2 )/cp_s;     % [K] Post-rotor total temperature (Euler equation, Farokhi2014, Eq. 8.23)
            TR      = Tt_r1/Tt_s;
            n       = (obj.efficiency*gamma_s)/(gamma_s-1);
            PR      = TR^n;
            pt_r    = pt_s * PR;
            
            [Tt_r, MassFrac_r, mdot_r] = flowMix(mdot_s, station_bleed_r.mdot, Tt_r1, station_bleed_r.total.T, MassFrac_s, station_bleed_r.MassFrac);

            
            %% Update outflow station
            total.T = Tt_r;
            total.p = pt_r;
            gasprop = getGasProp(Tt_r, MassFrac_r);
            cp_r    = gasprop(1);
            gamma_r = gasprop(2);
            R_r     = gasprop(3);
            updateStation(station_out, ['Conditions post-' obj.name], obj.station_out_ident, station_in_stator.static, total, mdot_r, V_ax);
            if ~isempty(obj.r_m_in_req)
                updatermean(station_out, obj.r_m_in_req);
            else
                updatermean(station_out, station_in_stator.r_mean);
            end
            updateCw(station_out, Vw_3);
            updateMassFrac(station_out, MassFrac_r);
            
            
            %% Calculate rotor blade
            zweifel_r           = 1;                                                                        % [-] Assume Zweifel coefficient as 1
            Re_throat_r         = 1*10^5;                                                                   % [-] Assume throat Reynolds number (should lie between 10^5 and 10^6 according to Farokhi Eq. 10.97)
            mu_0                = 1.7894*10^(-5); % Reference viscosity for air according to VosFarokhi2015
            T_0                 = 288.16; % Reference temperature for air according to VosFarokhi2015
            C                   = 120; % Sutherland's constant (air)
            S                   = 110; % Sutherland's constant (air) according to VosFarokhi2015
            mu_throat_r         = mu_0 * (station_out.static.T/T_0)^(3/2) *(T_0+S)/(station_out.static.T + S); %Sutherland's equation according to VosFarokhi
            nu_throat_r         = mu_throat_r/station_out.rho;                                              % [m^2/s] Kinematic viscosity at cruise altitude
            M_r                 = W_3/station_out.a;                                                        % [-] Relative rotor outflow Mach number
            
            if isempty(obj.rotorblade)
                obj.rotorblade = Blade([obj.name ' rotor blade'], 2*station_out.r_hub , 2*station_out.r_tip, obj.AR, obj.K_r, obj.material); 
            end
            if isempty(obj.mdot_bleed_r) || obj.mdot_bleed_r==0
                obj.rotorblade.cooled = false;
            else
                obj.rotorblade.cooled = true;
            end
            obj.solidity_r  = aerocalc_turb_Farokhi(obj.rotorblade, (station_out.r_tip - station_out.r_hub), station_out.r_mean, Re_throat_r, nu_throat_r, M_r, gamma_r, W_3, obj.beta_in_r, obj.beta_out_r, zweifel_r);
            obj.Nbladerot   = ceil(pi() * mean([obj.rotorblade.diameter_i, obj.rotorblade.diameter_o])*obj.solidity_r/obj.rotorblade.chord);
            
            %% Calculate rotor bleed requirements
            turbineNumber   = 1;    % [-] Setting for coolingFlow2, has no discernable effect in code
            if Tt_s > obj.T_blade_max % if temperature is too high
                rotor_cool_mdot = coolingFlow2(mdot_s, Tt_s, cp_s, station_bleed_r.total.T, 0, turbineNumber, obj.T_blade_max);
            else
                rotor_cool_mdot = 0;
            end
            obj.mdot_bleed_r = rotor_cool_mdot;
            updatemdot(station_bleed_r, obj.mdot_bleed_r);
            total   = station_bleed_r.total;
            total.p = pt_r;
            updateTotal(station_bleed_r, total);
            
            %% Calculate stage power
            obj.power   = (Tt_s - Tt_r1) * cp_s * mdot_s;
            
            %% Calculate rotor HT-ratio
            obj.HT_ratio = station_out.r_tip/station_out.r_hub;
            
            %% Calculate Blade pull stress
            obj.sigma_bp    = obj.Nbladerot * obj.rotorblade.mass * (0.5*mean([obj.rotorblade.diameter_i, obj.rotorblade.diameter_o]))*(2*pi()*obj.RPM/60)^2/(pi()*obj.rotorblade.diameter_i*obj.rotorblade.chord); % Lolis (2014) Eq. 3.58 

            
            %% Create disc
            obj.rotordisk = Disk([obj.name ' rotor disk'], obj.Shaft, obj.disctype, obj.RPM, obj.sigma_bp, obj.rotorblade.diameter_i, obj.material); % Use same material as blades
            updateCax(obj.rotordisk, obj.rotorblade.length/(1 +obj.rotorblade.chordclearance));
            
            
            %% Update stage length
            if ~isempty(obj.duct_in)
                obj.length  = obj.duct_in.length + obj.statorblade.length + obj.rotorblade.length;
            else
                obj.length  = obj.statorblade.length + obj.rotorblade.length;
            end
            updatexloc(station_out, (station_in.x_loc + obj.length));
            
            %% Determine RPM upper limit due to Mach number
            v_2_lim     = obj.M_crit * sqrt(gamma_s * R_s * Tt_s);
            rot_rat     = obj.rotorblade.length / (obj.length);
            V_ax_2      = station_in_stator.V;
            beta_2_lim  = acos(V_ax_2/v_2_lim);                                                                 % [rad] Maximum angle for beta_2
            DeltaTt     = Tt_s - Tt_r1;
            r_mean_out  = station_out.r_mean;
            alpha_out   = obj.alpha_out_r;
            omega_lim   = (DeltaTt * cp_s)/(2*r_mean_out) - V_ax*tan(alpha_out)/r_mean_out - tan(beta_2_lim)*V_ax_2;   % [rad/s] Limit rotational speed for beta_2_lim
            obj.rpm_lim = (omega_lim/(2*pi())) * 60;


            
        end
        
        function obj = shaftDiaset(obj, D_shaft)
            if isempty(D_shaft) || D_shaft<0
                obj.D_shaft = [];
            else
                obj.D_shaft = D_shaft;
            end
        end


    end
    
end
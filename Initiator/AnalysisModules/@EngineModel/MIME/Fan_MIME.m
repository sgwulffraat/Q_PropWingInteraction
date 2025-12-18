classdef Fan_MIME < Aerocomponent
    %% Single-stage fan component modelling class
    %% Models a fan with flow splitting between the rotor and stator
    %% Based on methods described by Lolis (2014)
    % -----------------------
    % Author data:
    % H.A. Mulder, 2018-05-17
    % halbemulder@gmail.com
    % -----------------------
   properties
       BPR;                         % mdot_bp/mdot_c
       RPM;                         % Component RPM (possibly obselete if available from Shaft?)
       rpm_lim;                     % Limit RPM
       power;                       % Component power consumption
       diameter_inflow_i=1.1;       % inflow inner diameter
       diameter_inflow_o=1.4;       % inflow outer diameter
       diameter_outflow_i_c=0.95;   % core outflow inner diameter
       diameter_outflow_o_c=1.00;   % core outflow outer diameter
       diameter_outflow_i_bp=1.00;  % bypass outflow inner diameter
       diameter_outflow_o_bp=1.05;  % bypass outflow outer diameter
       % Possibly add intermediate (between stator and rotor) diameters
       HT_ratio;                    % hub-to-tip ratio for stage  
       solidity_s_c;                % core stator solidity
       solidity_s_bp;               % bypass stator solidity
       solidity_r;                  % rotor solidity
       Nbladestat_c;                % Number of core stator blades
       Nbladestat_bp;               % Number of bypass stator blades
       Nbladerot;                   % Number of rotor blades
       Shaft;                       % Shaft identifier
       disctype='compFan';          % defaults to compFan
       V;                           % [m/s] AXIAL outflow velocity
       alpha_in_s_c;                % core stator absolute inflow angle [rad]
       alpha_out_s_c;               % core stator absolute outflow angle [rad]
       alpha_in_s_bp;               % bypass stator absolute inflow angle [rad]
       alpha_out_s_bp;              % bypass stator absolute outflow angle [rad]
       beta_in_r;                   % rotor relative inflow angle [rad]
       beta_out_r;                  % rotor relative outflow angle [rad]
       alpha_in_r;                  % rotor absolute inflow angle [rad]
       alpha_out_r;                 % rotor absolute outflow angle [rad]
       AR=2.5;                      % rotor blade aspect ratio (source: Lolis (2014), pg. 72)
       AR_s=3.5;                    % stator blade aspect ratio (source: Lolis (2014), pg. 72)
       rotordisk;                   % rotor disk object
       rotorblade;                  % rotor blade object
       statorblade_c;               % core stator blade object
       statorblade_bp;              % bypass stator blade object
       K=0.055;                     % Blade volume factor (0.055 for fan blades, 0.120 for compressor blades and 0.120+0.4*HT_ratio for HT_ratio>0.8
       TR=0.55;                     % Blade taper ratio, defaults to 0.55 (GTT ed 6, pg346)
       sigma_bp;                    % Blade pull stress
       station_in;                  % Inflow station number
       station_out;                 % Core outflow station number
       station_out_bp;              % Bypass outflow station number
       PRC;                         % Core pressure ratio
       PRD;                         % Bypass pressure ratio
       flow_object;                 % Core (and inflow) flow object
       flow_object_bp;              % Bypass flow object
       Flow_bp;                     % Bypass flow number
       efficiency;                  % Efficiency
       matdensity = 8050;           % Material density in kg/m^3 N.B. currently hardcoded steel density (8050) of dubious source. 
       M_limit=1.5;                 % Maximum allowable tip Mach number, based on GasTurbine Theory, 6th ed., pag 195
       deHallerCrit=0.69;           % Minimum allowable De Haller number, based on GasTurbine Theory, 6th ed., pag 197
       Lambda;                      % Degree of reaction
       dimrel='tip';                % Switch variable indicating which dimension is scaled over the rotor: 'hub' or 'tip'
       dimrel_fac=1;                % Factor describing post-rotor dimension in terms of pre-rotor dimension
       diameters;                   % Structure containing the diameters of the various components
       length_bp;                   % [m] Length of rotor + bypass stator (standard "length" property represents length of rotor + core stator)
       p_max;                       % [Pa] Maximum total pressure in component
       M_out;                       % [-] Outflow Mach number
       core_outflow_alpha;          % [rad] Core outflow swirl angle
       bypass_outflow_alpha;        % [rad] Bypass outflow swirl angle
   end
   
   
   methods
       function obj = Fan_MIME(name, Flow, Flow_bp, Shaft, station_in, station_out, station_out_bp, PRC, PRD, BPR, efficiency, material, M_out, dimrel, dimrel_fac, alpha_out_core, alpha_out_bypass)
           obj@Aerocomponent(name, Flow);
           obj.Flow_bp = Flow_bp;
           obj.Shaft = Shaft;
           obj.station_in = station_in;
           obj.station_out = station_out;
           obj.station_out_bp = station_out_bp;
           obj.efficiency = efficiency;
           obj.PRC = PRC;
           obj.PRD = PRD;
           obj.BPR = BPR;
           obj.material = material;
           obj.M_out = M_out;
           if nargin>=14 && ~isempty(dimrel)
               obj.dimrel = dimrel;
           else
               obj.dimrel = 'tip';
           end
           if nargin>=15 && ~isempty(dimrel_fac)
               obj.dimrel_fac = dimrel_fac;
           else
               obj.dimrel_fac = 1;
           end
           if nargin>=16 && ~isempty(alpha_out_core)
               obj.core_outflow_alpha = alpha_out_core; % [rad]
           else
               obj.core_outflow_alpha = 0; % [rad]
           end
           if nargin>=17 && ~isempty(alpha_out_bypass)
               obj.bypass_outflow_alpha = alpha_out_bypass; % [rad]
           else
               obj.bypass_outflow_alpha = 0; % [rad]
           end
           
           
           %% Build stage
           buildstage(obj);
       end
       
       function buildstage(obj)
           
           %% Build blades
           buildblades(obj);
          
           %% Check rotor solidity
           if isempty(obj.solidity_r) || obj.solidity_r == 0
%                warning(['Solidity of ' obj.name ' rotor not yet known. Setting number of rotor blades to 2.'])
               obj.Nbladerot   = 2;
           elseif obj.solidity_r <0
%                warning(['Negative solidity detected for ' obj.name ' rotor. Setting number of rotor blades to 2.'])
               obj.Nbladerot   = 2;
           else
               obj.Nbladerot   = ceil(pi() * 0.5 * (obj.rotorblade.diameter_i + obj.rotorblade.diameter_o) *obj.solidity_r/obj.rotorblade.chord);
           end
           
           
            
            
            
           %% Set rotor HT-ratio
           obj.HT_ratio = obj.diameter_inflow_i/obj.diameter_inflow_o;
            
           %% Calculate Blade pull stress
           tipspeed = (obj.RPM/(60))*(obj.diameter_inflow_o); % N.B. Not actual tip speed, missing a factor 2*pi, value according to Onat & Klees 1979
           obj.sigma_bp = (12*obj.rotorblade.density * tipspeed^2 / (obj.g * obj.TR)) * ((1-obj.HT_ratio^2)*0.5 + ((obj.TR-1)/12)*(1-obj.HT_ratio)*(1+3*obj.HT_ratio)); % eq source Onat & Klees
           
           %% Create disc
           obj.rotordisk = Disk([obj.name ' rotor disk'], obj.Shaft, obj.disctype, obj.RPM, obj.sigma_bp, obj.rotorblade.diameter_i, obj.material); % Use same material as blades
           updateCax(obj.rotordisk, obj.rotorblade.length);
           
           
           
           
           
           %% Check core stator solidity
           if isempty(obj.solidity_s_c) || obj.solidity_s_c == 0
               %warning(['Solidity of ' obj.name ' core stator not yet known. Setting number of core stator blades to 2.']);
               obj.Nbladestat_c   = 2;
           elseif obj.solidity_s_c <0
               warning(['Negative solidity detected for ' obj.name ' core stator. Setting number of core stator blades to 2.'])
               obj.Nbladestat_c   = 2;
           else
               obj.Nbladestat_c   = ceil(pi() * 0.5 * (obj.statorblade_c.diameter_i + obj.statorblade_c.diameter_o)*obj.solidity_s_c/obj.statorblade_c.chord);
           end
           
           
           %% Check bypass stator solidity
           if isempty(obj.solidity_s_bp) || obj.solidity_s_bp == 0
               %warning(['Solidity of ' obj.name ' bypass stator not yet known. Setting number of bypass stator blades to 2.'])
               obj.Nbladestat_bp   = 2;
           elseif obj.solidity_s_bp <0
               warning(['Negative solidity detected for ' obj.name ' bypass stator. Setting number of bypass stator blades to 2.'])
               obj.Nbladestat_bp   = 2;
           else
               obj.Nbladestat_bp   = ceil(pi() * 0.5 * (obj.statorblade_bp.diameter_i + obj.statorblade_bp.diameter_o) *obj.solidity_s_bp/obj.statorblade_bp.chord);
           end
           
           
       end
       
       function buildblades(obj)
           %% Find average blade diameters
           if ~isempty(obj.diameters)
               d_rot_avg_i      = 0.5 * (obj.diameters.d_rotor_in_i + obj.diameters.d_rotor_out_i);
               d_rot_avg_o      = 0.5 * (obj.diameters.d_rotor_in_o + obj.diameters.d_rotor_out_o);
               d_stat_c_avg_i   = 0.5 * (obj.diameters.d_stator_c_in_i + obj.diameters.d_stator_c_out_i);
               d_stat_c_avg_o   = 0.5 * (obj.diameters.d_stator_c_in_o + obj.diameters.d_stator_c_out_o);
               d_stat_bp_avg_i  = 0.5 * (obj.diameters.d_stator_bp_in_i + obj.diameters.d_stator_bp_out_i);
               d_stat_bp_avg_o  = 0.5 * (obj.diameters.d_stator_bp_in_o + obj.diameters.d_stator_bp_out_o);
           else
               d_rot_avg_i      = 0.1;
               d_rot_avg_o      = 1;
               d_stat_c_avg_i   = 0.1;
               d_stat_c_avg_o   = 0.5;
               d_stat_bp_avg_i  = 0.5;
               d_stat_bp_avg_o  = 1;
           end
           
           %% Create blade objects
           obj.rotorblade       = Blade([obj.name ' rotor blade'], d_rot_avg_i , d_rot_avg_o, obj.AR, obj.K, obj.material);
           obj.statorblade_c    = Blade([obj.name ' stator blade core'], d_stat_c_avg_i , d_stat_c_avg_o, obj.AR_s, obj.K, obj.material);
           obj.statorblade_bp   = Blade([obj.name ' stator blade bypass'], d_stat_bp_avg_i , d_stat_bp_avg_o, obj.AR_s, obj.K, obj.material);
           
           %% Find 
           obj.length       = obj.rotorblade.length + obj.statorblade_c.length;
           obj.length_bp    = obj.rotorblade.length + obj.statorblade_bp.length;
       end
       
       function mymass = getmass(obj)            
           %% Material properties
           t_switch = 0.05;         %[m] Maximum material thickness before switching to kevlar reinforcement is 5cm (guesstimate)
           E_mod_kev = 124*10^9;    %[Pa] Kevlar Young's modulus (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
           sigma_kev = 3.6*10^9;    %[Pa] Kevlar yield strength (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
           rho_kev = 1044;          %[kg/m^3] Kevlar density (source: http://www.dupont.com/content/dam/dupont/products-and-services/fabrics-fibers-and-nonwovens/fibers/documents/DPT_Kevlar_Technical_Guide_Revised.pdf)
           t_min = 0.001; %[m] Minimum material thickness (guesstimate)
           
           %% Determine coupling hardware mass contribution
%            m_couplinghardware = convmass((0.75*2*pi()*convlength((obj.rotorblade.length + obj.statorblade_c.length),'m','in')*0.075*convdensity(obj.matdensity,'kg/m^3','lbm/in^3')),'lbm','kg'); % eq. source Pera et al
           m_couplinghardware   = 0.75 * pi()*obj.rotorblade.diameter_i * convlength(0.075, 'in', 'm') * obj.length * obj.matdensity; % Source: Onat & Klees 1979, Eq. 8
           
            %% Determine thickness for pressure criterion
            if isempty(obj.sigma_yield)
                getdensity(obj);
            end
            t_pres_comp = obj.p_max * max([obj.diameter_inflow_o, obj.diameter_outflow_o_bp]) /(2 * obj.sigma_yield);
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
                    
            
            
            %m_case_r = pi()*obj.diameter_inflow_o*obj.rotorblade.length*t_use*obj.matdensity; % eq. source Onat & Klees
            m_case_s_c = pi()*obj.diameters.d_stator_c_in_o*obj.statorblade_c.length*t_pres*obj.matdensity; % eq. source Onat & Klees
            m_case_s_bp = pi()*obj.diameters.d_stator_bp_in_o*obj.statorblade_bp.length*t_pres*obj.matdensity; % eq. source Onat & Klees
           
           %% Determine nosecone mass contribution
           l_nosecone = obj.diameters.d_rotor_in_i * obj.rotorblade.length/(obj.diameters.d_rotor_out_i - obj.diameters.d_rotor_in_i);
           l_nosecone(l_nosecone>(2*obj.rotorblade.length)) = 2*obj.rotorblade.length; % Limit nosecone length to twice the rotor length (source: Lolis(2014), pg 75)
           A_nosecone = pi() * obj.diameters.d_rotor_in_i * sqrt(obj.diameters.d_rotor_in_i^2 + l_nosecone^2);
           t_nosecone = 0.005; % [m] Assume t=5mm(source: Lolis(2014), pg 75)
           rho_nosecone = 1500; % [kg/m^3] Assumption based on fiberglass density of 0.055lb/in^3 from dubious source
           m_nosecone = A_nosecone * t_nosecone * rho_nosecone;
           
           %% Determine total mass estimate
           mymass = getmass(obj.rotordisk) ...
               + obj.Nbladestat_c * getmass(obj.statorblade_c)...
               + obj.Nbladestat_bp * getmass(obj.statorblade_bp)...
               + obj.Nbladerot * getmass(obj.rotorblade)...
               + m_couplinghardware...
               + m_nosecone...
               + m_case_r + m_case_s_c + m_case_s_bp;
           obj.mass=mymass;
           
       end
       
       function obj = aerocalc(obj, flow_obj, flow_obj_bp, shaft_obj)% Procedure according to Lolis (2014)
           %% Find inflow and core outflow stations
           isfound_outstation_c=false;
           for i=1:length(flow_obj.stations)
                if flow_obj.stations(i).number == obj.station_in
                    station_in = flow_obj.stations(i);
                elseif flow_obj.stations(i).number == obj.station_out
                    station_out_c = flow_obj.stations(i);
                    isfound_outstation_c = true;
                end
           end
           
           %% Find bypass outflow station
           isfound_outstation_bp=false;
           for i=1:length(flow_obj_bp.stations)
                if flow_obj_bp.stations(i).number == obj.station_out_bp
                    station_out_bp = flow_obj_bp.stations(i);
                    isfound_outstation_bp=true;
                end
           end
           
           
           
           %% Calculate inflow parameters
           totaltostatic(station_in);
            
            [obj, total_c, total_bp, mdot_c, mdot_bp, rotor_out] = rotorcalc(obj, station_in, shaft_obj);

           
           

           %% Calculate all other parameters at stator outlet
           
           
               
           %% Estimate stator exit properties
           %% Assume no losses over stators
           stator_c_out.total   = total_c;
%            stator_c_out.V       = station_in.V; % [m/s] Assume no axial velocity change over stator
           T_c_out              = stator_c_out.total.T/(1 + ((station_in.gamma - 1)/2)*obj.M_out^2);
           V_abs_c_out          = obj.M_out * sqrt(station_in.gamma * station_in.R * T_c_out);
           stator_c_out.MassFrac= station_in.MassFrac; % Assume no composition change over stator
           
           stator_bp_out.total      = total_bp;
%            stator_bp_out.V          = station_in.V; % [m/s] Assume no axial velocity change over stator
           T_bp_out                 = stator_bp_out.total.T/(1 + ((station_in.gamma - 1)/2)*obj.M_out^2);
           V_abs_bp_out             = obj.M_out * sqrt(station_in.gamma * station_in.R * T_bp_out);
           stator_bp_out.MassFrac   = station_in.MassFrac; % Assume no composition change over stator
           
           %% Load stator outlet flow angles
           if ~isempty(obj.core_outflow_alpha)
               stator_c_out.alpha_s_c   = obj.core_outflow_alpha;
               stator_c_out.c_w         = V_abs_c_out * sin(stator_c_out.alpha_s_c);
           elseif isfound_outstation_c == false || isempty(station_out_c.c_w)
               stator_c_out.alpha_s_c   = 0; % [rad] Assume core stator outflow is axial
               stator_c_out.c_w         = 0; % [m/s] Therefore assume tangential velocity is zero as well
           elseif ~isempty(station_out_c.V) && (station_out_c.V~=0) && ~isempty(obj.core_outflow_alpha)
               stator_c_out.alpha_s_c   = obj.core_outflow_alpha; % [rad]
               stator_c_out.c_w         = tan(stator_c_out.alpha_s_c) * station_out_c.V; % [m/s]
           elseif ~isempty(station_out_c.V) && (station_out_c.V~=0)
%                stator_c_out.alpha_s_c   = atan(station_out_c.c_w/station_out_c.V); % [rad] Calculate core stator outflow angle
               stator_c_out.alpha_s_c   = asin(station_out_c.c_w/V_abs_c_out); % [rad] Calculate core stator outflow angle
               stator_c_out.c_w         = station_out_c.c_w; % [m/s] Copy tangential velocity
           end
           stator_c_out.V               = V_abs_c_out*cos(stator_c_out.alpha_s_c);
           
           if ~isempty(obj.bypass_outflow_alpha)
               stator_bp_out.alpha_s_bp = obj.bypass_outflow_alpha;
               stator_bp_out.c_w        = V_abs_bp_out * sin(stator_bp_out.alpha_s_bp);
           elseif isfound_outstation_bp == false || isempty(station_out_bp.c_w)
               stator_bp_out.alpha_s_bp = 0; % [rad] Assume bypass stator outflow is axial
               stator_bp_out.c_w        = 0; % [m/s] Therefore assume tangential velocity is zero as well
           elseif ~isempty(station_out_bp.V) && (station_out_bp.V~=0) && ~isempty(obj.bypass_outflow_alpha)
               stator_bp_out.alpha_s_bp = obj.bypass_outflow_alpha; % [rad]
               stator_bp_out.c_w        = tan(stator_bp_out.alpha_s_bp) * station_out_bp.V; % [m/s]
           elseif ~isempty(station_out_bp.V) && (station_out_bp.V~=0)
%                stator_bp_out.alpha_s_bp = atan(station_out_bp.c_w/station_out_bp.V); % [rad] Calculate bypass stator outflow angle
               stator_bp_out.alpha_s_bp = asin(station_out_bp.c_w/V_abs_bp_out); % [rad] Calculate bypass stator outflow angle
               stator_bp_out.c_w        = station_out_bp.c_w; % [m/s] Copy tangential velocity
           end
           stator_bp_out.V              = V_abs_bp_out*cos(stator_bp_out.alpha_s_bp);
           
           %% Write stator exit properties
           if isfound_outstation_c == true
               updateTotal(station_out_c, stator_c_out.total);
               updateCw(station_out_c, stator_c_out.c_w);
               updateV(station_out_c, stator_c_out.V);
               updateMassFrac(station_out_c, stator_c_out.MassFrac);
           else
               station_out_c = Station(['Post-' obj.name ' core outflow conditions'], obj.station_out, [], stator_c_out.total, mdot_c);
               updateV(station_out_c, stator_c_out.V);
               updateCw(station_out_c, stator_c_out.c_w);
               updateMassFrac(station_out_c, stator_c_out.MassFrac);
               addStation(flow_obj, station_out_c);
           end
           
           
           
           
           if isfound_outstation_bp == true
               updateTotal(station_out_bp, stator_bp_out.total);
               updateCw(station_out_bp, stator_bp_out.c_w);
               updateV(station_out_bp, stator_bp_out.V);
               updateMassFrac(station_out_bp, stator_bp_out.MassFrac);
           else
               station_out_bp = Station(['Post-' obj.name ' bypass outflow conditions'], obj.station_out_bp, [], stator_bp_out.total, mdot_bp);
               updateV(station_out_bp, stator_bp_out.V);
               updateCw(station_out_bp, stator_bp_out.c_w);
               updateMassFrac(station_out_bp, stator_bp_out.MassFrac);
               addStation(flow_obj_bp, station_out_bp);
           end
           

           %% Assume constant post-rotor core hub and bypass tip radius
           stator_c_out.r_i_c   = rotor_out.r_i_c;
           stator_c_out.r_o_c   = sqrt(station_out_c.area/pi() + stator_c_out.r_i_c^2); % [m] core stator outlet outer radius
           stator_c_out.r_m_c   = 0.5 * (stator_c_out.r_o_c + stator_c_out.r_i_c); % [m] core stator outlet mean radius
           updatermean(station_out_c, stator_c_out.r_m_c);
           
           
           stator_bp_out.r_o_bp  = rotor_out.r_o_bp; % [m] bypass stator outlet outer radius
           stator_bp_out.r_i_bp  = sqrt(stator_bp_out.r_o_bp^2 - station_out_bp.area/pi() ); % [m] bypass stator outlet outer radius
           stator_bp_out.r_m_bp  = 0.5 * (stator_bp_out.r_o_bp + stator_bp_out.r_i_bp); % [m] bypass stator outlet mean radius
           updatermean(station_out_bp, stator_bp_out.r_m_bp);
           
           
           
           %% Write diameters to object properties
           obj.diameter_outflow_i_c     = 2 * stator_c_out.r_i_c;   % core outflow inner diameter
           obj.diameter_outflow_o_c     = 2 * stator_c_out.r_o_c;   % core outflow outer diameter
           obj.diameter_outflow_i_bp    = 2 * stator_bp_out.r_i_bp; % bypass outflow inner diameter
           obj.diameter_outflow_o_bp    = 2 * stator_bp_out.r_o_bp; % bypass outflow outer diameter
           
           
           %% Establish solidity using diffusion factors (source: Lolis, 2014, eq. 3.39)
           DF_hub   = 0.6;    % Assume diffusion factor DF=0.6 at blade hub (source: Lolis, 2014, pg 57)
           % Rotor
           C_w_1_r_h    = station_in.c_w * station_in.r_mean / (0.5 * obj.diameter_inflow_i);   % Rotor inlet whirl velocity component at blade hub (assume free vortex condition) 
           C_w_2_r_h    = rotor_out.c_w_c * rotor_out.r_m_c / (rotor_out.r_i_c);                % Rotor outlet whirl velocity component at blade hub (assume free vortex condition)
           V_1_r_h      = sqrt(station_in.V^2 + C_w_1_r_h^2);                                   % Rotor absolute inflow velocity at the hub
           V_2_r_h      = sqrt(rotor_out.V^2 + C_w_2_r_h^2);                                    % Rotor absolute outflow velocity at the hub
           pitch_to_chord_r  = (DF_hub - 1 + (V_2_r_h/V_1_r_h)) * V_1_r_h / abs(C_w_2_r_h - C_w_1_r_h); % Issue: currently two different outflow sets: core and bypass, with possibly differen C_w's and therefore V's
           obj.solidity_r = 1/pitch_to_chord_r;
			
           %% Bypass stator
           C_w_1_sbp_h  = rotor_out.c_w_bp * rotor_out.r_m_bp / rotor_out.r_i_bp;               % bypass stator inlet whirl velocity component at blade hub (assume free vortex condition) 
           C_w_2_sbp_h  = stator_bp_out.c_w * stator_bp_out.r_m_bp / (stator_bp_out.r_i_bp); % bypass stator outlet whirl velocity component at blade hub (assume free vortex condition)
           V_1_sbp_h    = sqrt(rotor_out.V^2 + C_w_1_sbp_h^2);                                        % bypass stator absolute inflow velocity at the hub
           V_2_sbp_h    = sqrt(stator_bp_out.V^2 + C_w_2_sbp_h^2);                                        % bypass stator absolute outflow velocity at the hub
           pitch_to_chord_sbp  = (DF_hub - 1 + (V_2_sbp_h/V_1_sbp_h)) * V_1_sbp_h / abs(C_w_2_sbp_h - C_w_1_sbp_h);
           obj.solidity_s_bp = 1/pitch_to_chord_sbp;
			
           %% Core stator
           C_w_1_sc_h   = rotor_out.c_w_c * rotor_out.r_m_c / rotor_out.r_i_c;                  % core stator inlet whirl velocity component at blade hub (assume free vortex condition) 
           C_w_2_sc_h   = stator_c_out.c_w * stator_c_out.r_m_c / (stator_c_out.r_i_c);       % core stator outlet whirl velocity component at blade hub (assume free vortex condition)
           V_1_sc_h     = sqrt(rotor_out.V^2 + C_w_1_sc_h^2);                                         % core stator absolute inflow velocity at the hub
           V_2_sc_h     = sqrt(stator_c_out.V^2 + C_w_2_sc_h^2);                                         % core stator absolute outflow velocity at the hub
           pitch_to_chord_sc  = (DF_hub - 1 + (V_2_sc_h/V_1_sc_h)) * V_1_sc_h / abs(C_w_2_sc_h - C_w_1_sc_h);
           obj.solidity_s_c = 1/pitch_to_chord_sc;
           
           
           %% Calculate limit RPM based on rotor tip Mach number
            r_outer_rotor   = 0.5 * obj.diameter_inflow_o;                          % Assume (maximum) rotor diameter as compressor inlet outer diameter
%             a_rotor_in      = station_in.a;                                         % retrieve local sonic velocity
            a_rotor_in      = mean([station_in.a, station_out_bp.a]);                                        % retrieve local sonic velocity, assume bypass outflow sonic velocity
            V_lim_rotor     = obj.M_limit * a_rotor_in;                             % Calculate local limit velocity based on M_limit
            V_rot_lim_rotor = sqrt(V_lim_rotor^2 - station_in.V^2);                 % Determine rotational limit velocity component
            obj.rpm_lim     = 60 * V_rot_lim_rotor / (2 * pi() * r_outer_rotor);    % Determine limit RPM
            
            %% Write to obj.diameters structure for diameter transfer to other methods
            obj.diameters.d_rotor_in_i      = obj.diameter_inflow_i;
            obj.diameters.d_rotor_in_o      = obj.diameter_inflow_o;
            obj.diameters.d_rotor_out_i     = 2 * rotor_out.r_i_c;
            obj.diameters.d_rotor_out_o     = 2 * rotor_out.r_o_bp;
            obj.diameters.d_stator_c_in_i   = 2 * rotor_out.r_i_c;
            obj.diameters.d_stator_c_in_o   = 2 * rotor_out.r_o_c;
            obj.diameters.d_stator_c_out_i  = 2 * stator_c_out.r_i_c;
            obj.diameters.d_stator_c_out_o  = 2 * stator_c_out.r_o_c;
            obj.diameters.d_stator_bp_in_i  = 2 * rotor_out.r_i_bp;
            obj.diameters.d_stator_bp_in_o  = 2 * rotor_out.r_o_bp;
            obj.diameters.d_stator_bp_out_i = 2 * stator_bp_out.r_i_bp;
            obj.diameters.d_stator_bp_out_o = 2 * stator_bp_out.r_o_bp;
            
            
            %% Build stage
            buildstage(obj);
            updateDshaft(obj.rotordisk, shaft_obj.diameter);
            
            %% Write power to Shaft Station
            flowstation = obj.station_out;
            flownumber = flow_obj.number;
            iswritten = false;
            for i=1:length(shaft_obj.stations)
                if shaft_obj.stations(i).number == obj.station_in
                    shaft_obj.stations(i).power = obj.power;
                    shaft_obj.stations(i).direction = -1;
                    shaft_obj.stations(i).Flow = flownumber;
                    shaft_obj.stations(i).flowstation = flowstation;
                    shaft_obj.stations(i).rpm_lim = obj.rpm_lim;
                    iswritten = true;
                end
            end
            if iswritten == false
                shaft_station = Shaftstation([obj.name '-Shaft-Station'], obj.station_in, obj.power, -1, flowstation, flownumber);
                shaft_station.rpm_lim = obj.rpm_lim;
                shaft_obj.stations = [shaft_obj.stations, copy(shaft_station)];
            end
            clear iswritten shaft_station;
            
            %% Update x locations of stations
            updatexloc(station_out_c, (station_in.x_loc + obj.length)); %#ok<*PROPLC>
            updatexloc(station_out_bp, (station_in.x_loc + obj.length_bp));
            
            
            %% Set property obj.p_max to max total pressure
            obj.p_max = max([station_in.total.p, station_out_c.total.p, station_out_bp.total.p]);
       end
       
       function [obj] = setdimrel(obj, dimrel, dimrel_fac)
            switch dimrel
                case 'tip'
                    obj.dimrel = dimrel;
                case 'hub'
                    obj.dimrel = dimrel;
%                 case 'mean'
%                     obj.dimrel = dimrel;
                otherwise
                    warning([obj.name ' dimensional relation identifier ' dimrel ' not recognised. Current value ' obj.dimrel ' left in use.']);
            end
            if dimrel_fac>0
                obj.dimrel_fac = dimrel_fac;
            else
                warning([ obj.name ' dimensional relation factor invalid (too low). Current value of ' num2str(obj.dimrel_fac) ' left in use.']);
            end
       end
        
       function [obj, total_c, total_bp, mdot_c, mdot_bp, rotor_out] = rotorcalc(obj, station_in, shaft_obj)
           %% Calculate post-rotor total properties
           %% Assume total pressure and temperature change occur purely over rotor
           n            = (1/obj.efficiency)*((station_in.gamma -1)/station_in.gamma);
           TRC          = obj.PRC^n;    % Core temperature ratio
           TRD          = obj.PRD^n;    % Bypass temperature ratio
           total_c.p    = station_in.total.p * obj.PRC;     % Core post-rotor total pressure
           total_bp.p   = station_in.total.p * obj.PRD;     % Bypass post-rotor total pressure
           total_c.T    = station_in.total.T * TRC;         % Core post-rotor total temperature
           total_bp.T   = station_in.total.T * TRD;         % Bypass post-rotor total temperature
           Tt_out_c_is  = station_in.total.T * TRC^obj.efficiency;   % Core post-rotor isentropic total temperature
           Tt_out_bp_is = station_in.total.T * TRD^obj.efficiency;   % Bypass post-rotor isentropic total temperature
           %% Calculate total rotor work
           mdot_c   = station_in.mdot * 1/(obj.BPR + 1);        % Set core massflow
           mdot_bp  = station_in.mdot * obj.BPR/(obj.BPR + 1);  % Set bypass massflow
           P_c      = mdot_c * station_in.cp * (total_c.T - station_in.total.T);    % Core flow rotor power
           P_c_is   = mdot_c * station_in.cp * (Tt_out_c_is - station_in.total.T);  % Core flow rotor isentropic power (as transferred to fluid)
           P_bp     = mdot_bp * station_in.cp * (total_bp.T - station_in.total.T);  % Bypass flow rotor power
           P_bp_is  = mdot_bp * station_in.cp * (Tt_out_bp_is - station_in.total.T);  % Bypass flow rotor isentropic power (as transferred to fluid)
           P_rot    = P_c + P_bp;
           obj.power= P_rot;
           
           
           
           
           %% Calculate inflow dimensions
           obj.diameter_inflow_i = 2 * station_in.r_hub;
           obj.diameter_inflow_o = 2 * station_in.r_tip;
           %% Assume uniform inflow (massflow and area are directly related)
           area_c   = station_in.area * 1/(obj.BPR + 1);
           area_bp  = station_in.area - area_c;
           r_in_div = sqrt(area_c/pi() + (0.5*obj.diameter_inflow_i)^2);
           if imag(r_in_div) ~=0
               error(['Rotor outflow division radius estimate ' num2str(r_in_div,3) ' = sqrt(area_c/pi() + (0.5*obj.diameter_inflow_i)^2) = sqrt(' num2str(area_c,3) '/' num2str(pi(),3) ' + (0.5*' num2str(obj.diameter_inflow_i,3) ')^2) has a non-zero(' num2str(imag(r_in_div),3) 'i) imaginary part.'])
           end
           r_m_c    = mean([0.5*obj.diameter_inflow_i, r_in_div]); % Core inflow portion mean radius
           r_m_bp   = mean([0.5*obj.diameter_inflow_o, r_in_div]); % Bypass inflow portion mean radius
           
           %% Load rotational speed from shaft
           obj.RPM = shaft_obj.RPM;
           
           
           
           %% Determine rotor outlet tip OR hub diameter (assume (almost) constant over rotor)
           switch obj.dimrel
               case 'tip'
                   dimrel_fac_use = obj.dimrel_fac;
                   greenlight_hubdia = false;
                   while greenlight_hubdia == false
                       rotor_out.d_t = obj.diameter_inflow_o * sqrt(dimrel_fac_use); % Defined post-rotor tip diameter
                       rotor_out.r_i_bp = r_in_div; % Initial post-rotor bypass inner radius
                       %% N.B. Iterate from this point!
                       greenlight_BP = false;

                       while greenlight_BP ~= true
                           %% Find rotor outlet mean diameter
%                            rotor_out.r_m_bp = 0.5 * (0.5 * rotor_out.d_t + rotor_out.r_i_bp);
                           rotor_out.r_m_bp = mean([0.5 * rotor_out.d_t, rotor_out.r_i_bp]);
                           if imag(rotor_out.r_m_bp) ~=0
                               error(['Rotor bypass outflow mean radius estimate ' num2str(rotor_out.r_m_bp,3) ' = mean([0.5 * rotor_out.d_t, rotor_out.r_i_bp]) = mean([0.5 * ' num2str(rotor_out.d_t,3) ', ' num2str(rotor_out.r_i_bp,3) ']) has a non-zero(' num2str(imag(rotor_out.r_m_bp),3) 'i) imaginary part.'])
                           end
                           rotor_out.r_o_bp = 0.5 * rotor_out.d_t;

                           %% Use Lolis (2014) eq. 3.22 to find U_r_in and U_r_out
                           U_r_in_bp    = r_m_bp * 2 * pi() * obj.RPM/60;
                           U_r_out_bp   = rotor_out.r_m_bp * 2 * pi() * obj.RPM/60;
                           if imag(U_r_out_bp) ~=0
                               error(['Rotor bypass outflow rotational velocity ' num2str(U_r_out_bp,3) ' = (rotor_out.r_m_bp * 2 * pi() * obj.RPM/60 = ' num2str(rotor_out.r_m_bp,3) ' * 2 * pi() * ' num2str(obj.RPM,3) '/60 has a non-zero(' num2str(imag(U_r_out_bp),3) 'i) imaginary part.'])
                           end

                           %% Use Lolis (2014) eq. 3.24 to find Cw_r_o
                           Cw_r_out_bp = ((P_bp_is / mdot_bp) + U_r_in_bp * station_in.c_w * (station_in.r_mean/r_m_bp))/U_r_out_bp; % Corrected for split into core and bypass components, assuming c_w is inversely proportional to r
                           if imag(Cw_r_out_bp) ~=0
                               error(['Rotor bypass outflow whirl velocity ' num2str(Cw_r_out_bp,3) ' = ((P_bp_is / mdot_bp) + U_r_in_bp * station_in.c_w * (station_in.r_mean/r_m_bp))/U_r_out_bp = ((' num2str(P_bp_is,3) ' / ' num2str(mdot_bp,3) ') + ' num2str(U_r_in_bp,3) ' * ' num2str(station_in.c_w,3) ' * (' num2str(station_in.r_mean,3) '/' num2str(r_m_bp,3) '))/' num2str(U_r_out_bp,3) ' has a non-zero(' num2str(imag(Cw_r_out_bp),3) 'i) imaginary part.'])
                           end

                           %% Find alpha_r_o and C_abs from V_ax and Cw_r_o
                           C_abs_bp         = sqrt(station_in.V^2 + Cw_r_out_bp^2);
                           if imag(C_abs_bp) ~=0
                               error(['Rotor bypass outflow absolute velocity ' num2str(C_abs_bp,3) ' = sqrt(station_in.V^2 + Cw_r_out_bp^2) = sqrt(' num2str(station_in.V,3) '^2 + ' num2str(Cw_r_out_bp,3) '^2) has a non-zero(' num2str(imag(C_abs_bp),3) 'i) imaginary part.'])
                           end
    %                        alpha_r_out_bp   = atan(Cw_r_out_bp/station_in.V); % [rad] unused?

                           %% Use Lolis (2014) eq. 3.7 to find T_r_o (static)
                           gp           = getGasProp(total_bp.T, station_in.MassFrac);
                           cp_bp        = gp(1);
                           gamma_bp     = gp(2);
                           R_bp         = gp(3);
                           static_bp.T  = total_bp.T - (C_abs_bp^2/(2 * cp_bp));
                           if imag(static_bp.T) ~=0
                               error(['Rotor bypass outflow static temperature ' num2str(static_bp.T,3) ' = total_bp.T - (C_abs_bp^2/(2 * cp_bp)) = ' num2str(total_bp.T,3) ' - (' num2str(C_abs_bp,3) '^2/(2 * ' num2str(cp_bp,3) ')) has a non-zero(' num2str(imag(static_bp.T),3) 'i) imaginary part.'])
                           elseif static_bp.T<=0
                               station_in
                               station_in.total
                               obj.PRD
                               TRD
                               total_bp
                               static_bp
                               error(['Rotor bypass outflow static temperature ' num2str(static_bp.T,3) ' = total_bp.T - (C_abs_bp^2/(2 * cp_bp)) = ' num2str(total_bp.T,3) ' - (' num2str(C_abs_bp,3) '^2/(2 * ' num2str(cp_bp,3) ')) is smaller than 0.'])
                           end

                           %% Use Lolis (2014) eq. 3.6 to find M_abs
                           M_abs_bp     = C_abs_bp/sqrt(gamma_bp * R_bp * static_bp.T);
                           if imag(M_abs_bp) ~=0
                               error(['Rotor bypass outflow absolute Mach number ' num2str(M_abs_bp,3) ' = C_abs_bp/sqrt(gamma_bp * R_bp * static_bp.T) = ' num2str(C_abs_bp,3) '/sqrt(' num2str(gamma_bp,3) ' * ' num2str(R_bp,3) '* ' num2str(static_bp.T,3) ') has a non-zero(' num2str(imag(M_abs_bp),3) 'i) imaginary part.'])
                           end

                           %% Use Lolis (2014) eq. 3.12 to find p_r_o (static)
                           static_bp.p  = total_bp.p / ((1 + ((gamma_bp - 1)/2) * M_abs_bp^2)^(gamma_bp/(gamma_bp - 1)));
                           if imag(static_bp.p) ~=0
                               error(['Rotor bypass outflow static pressure ' num2str(static_bp.p,3) '= total_bp.p / ((1 + ((gamma_bp - 1)/2) * M_abs_bp^2)^(gamma_bp/(gamma_bp - 1)))= ' num2str(total_bp.p,3) '/ ((1 + ((' num2str(gamma_bp,3) ' - 1)/2) * ' num2str(M_abs_bp,3) '^2)^(' num2str(gamma_bp,3) '/(' num2str(gamma_bp,3) ' - 1)))) has a non-zero(' num2str(imag(static_bp.p),3) 'i) imaginary part.'])
                           end

                           %% Use Lolis (2014) eq. 3.10 to find rho_r_o
                           static_bp.rho= static_bp.p/(R_bp * static_bp.T);
                           if station_in.rho > static_bp.rho
%                                error(['Unexpected rotor bypass outflow density ' num2str(static_bp.rho,3) ': value expected to be higher than rotor bypass inflow density ' num2str(station_in.rho,3)])
                           end
                           if imag(static_bp.rho) ~=0
                               error(['Rotor bypass outflow static density ' num2str(static_bp.rho,3) '= static_bp.p/(R_bp * static_bp.T)=' num2str(static_bp.p,3) '/(' num2str(R_bp,3) ' * ' num2str(static_bp.T,3) ') has a non-zero(' num2str(imag(static_bp.rho),3) 'i) imaginary part.'])
                           end

                           %% Find post-rotor bypass flow area A_r_bp
                           A_r_bp   = mdot_bp/(static_bp.rho * station_in.V); % Assume constant axial velocity
%                            if A_r_bp > area_bp
%                                error(['Irrealistic rotor bypass outflow area ' num2str(A_r_bp,3) ': value expected to be lower than rotor bypass inflow area ' num2str(area_bp,3)])
%                            end
                           if imag(A_r_bp) ~=0
                               error(['Rotor bypass outflow area ' num2str(A_r_bp,3) '= mdot_bp/(static_bp.rho * station_in.V)=' num2str(mdot_bp,3) '/(' num2str(static_bp.rho,3) ' * ' num2str(station_in.V,3) ') has a non-zero(' num2str(imag(A_r_bp),3) 'i) imaginary part.'])
                           end

                           %% Check if feasible
%                            if (A_r_bp*(obj.BPR+1)/obj.BPR)-((rotor_out.d_t/2)^2*pi())>=0 % If the configuration would lead to a negative outflow inner radius...
%                                rotor_out.d_t = 1.01*2*sqrt(A_r_bp*(obj.BPR+1)/(obj.BPR*pi())); % Update tip diameter to suitable value
% %                            elseif rotor_out.d_t ~= obj.diameter_inflow_o * sqrt(dimrel_fac_use) % Check if tip diameter was modified
% %                                % Check if original tip diameter proves feasible
% %                                if (A_r_bp*(obj.BPR+1)/obj.BPR)-((obj.diameter_inflow_o * sqrt(dimrel_fac_use)/2)^2*pi())<-0.1
% %                                    rotor_out.d_t = mean([rotor_out.d_t, obj.diameter_inflow_o * sqrt(dimrel_fac_use)]); % set original tip diameter
% %                                elseif rotor_out.d_t - 1.02*2*sqrt(A_r_bp*(obj.BPR+1)/(obj.BPR*pi()))<-0.1 % Else update to closest feasible value if this is lower than currently used value
% %                                    rotor_out.d_t = 1.02*2*sqrt(A_r_bp*(obj.BPR+1)/(obj.BPR*pi()));    
% %                                end
%                            end

                           %% Calculate rotor_out.r_i_bp
                           if ((0.5*rotor_out.d_t)^2 - A_r_bp/pi())<=0
                               greenlight_hubdia = false;
                               dimrel_fac_use = dimrel_fac_use*1.01;
                               clear rotor_out
                               break
                           else
                               rotor_out.r_i_bp_new     = sqrt((0.5*rotor_out.d_t)^2 - A_r_bp/pi());
                               %disp(['New rotor outflow bypass inner diameter ' num2str(rotor_out.r_i_bp_new,3) '= sqrt(' num2str(rotor_out.d_t/2,3) '^2 - ' num2str(A_r_bp,3) '/' num2str(pi(),3) ').'])
                               greenlight_hubdia = true;
                           end
                            
                           %% Exit loop in case of <1% change in bypass inner radius
                           if abs((rotor_out.r_i_bp_new - rotor_out.r_i_bp)/rotor_out.r_i_bp)<0.01  
                               greenlight_BP        = true;
                               rotor_out.cp_bp      = cp_bp;
                               rotor_out.gamma_bp   = gamma_bp;
                               rotor_out.R_bp       = R_bp;
                               rotor_out.c_w_bp     = Cw_r_out_bp;
                           end
                           %% update diameter assumption to match dot(m)_r_o with inlet massflow (re-iterate!)
                           rotor_out.r_i_bp     = rotor_out.r_i_bp_new;
                       end
                       
                       
                       if greenlight_hubdia == true
                           rotor_out.r_o_c  = rotor_out.r_i_bp;
                           rotor_out.r_i_c  = 0.5 * obj.diameter_inflow_i * sqrt(dimrel_fac_use); % Initial post-rotor core inner radius assumption
                       end
                       %% N.B. Iterate from this point!
                       greenlight_c = false;

                       while greenlight_c ~= true && greenlight_hubdia == true
                           %% Find rotor outlet mean diameter
                           rotor_out.r_m_c = 0.5 * (rotor_out.r_i_c + rotor_out.r_o_c);

                           %% Use Lolis (2014) eq. 3.22 to find U_r_in and U_r_out
                           U_r_in_c     = r_m_c * 2 * pi() * obj.RPM/60;
                           U_r_out_c    = rotor_out.r_m_c * 2 * pi() * obj.RPM/60;

                           %% Use Lolis (2014) eq. 3.24 to find Cw_r_o
                           Cw_r_out_c   = ((P_c_is / mdot_c) + U_r_in_c * station_in.c_w* (station_in.r_mean/r_m_c))/U_r_out_c;

                           %% Find alpha_r_o and C_abs from V_ax and Cw_r_o
                           C_abs_c          = sqrt(station_in.V^2 + Cw_r_out_c^2);
    %                        alpha_r_out_c 	= atan(Cw_r_out_c/station_in.V); % [rad] Unused?

                           %% Use Lolis (2014) eq. 3.7 to find T_r_o (static)
                           gp           = getGasProp(total_c.T, station_in.MassFrac);
                           cp_c         = gp(1);
                           gamma_c      = gp(2);
                           R_c          = gp(3);
                           static_c.T   = total_c.T - (C_abs_c^2/(2 * cp_c));

                           %% Use Lolis (2014) eq. 3.6 to find M_abs
                           M_abs_c     = C_abs_c/sqrt(gamma_c * R_c * static_c.T);

                           %% Use Lolis (2014) eq. 3.12 to find p_r_o (static)
                           static_c.p  = total_c.p / ((1 + ((gamma_c - 1)/2) * M_abs_c^2)^(gamma_c/(gamma_c - 1)));

                           %% Use Lolis (2014) eq. 3.10 to find rho_r_o
                           static_c.rho= static_c.p/(R_c * static_c.T);
                           if station_in.rho > static_c.rho
%                                warning(['Unexpected rotor core outflow density ' num2str(static_c.rho,3) ': value expected to be higher than rotor core inflow density ' num2str(station_in.rho,3)])
                           end

                           %% Find post-rotor core flow area A_r_c
                           A_r_c   = mdot_c/(static_c.rho * station_in.V); % Assume constant axial velocity
                           if A_r_c > area_c
%                                warning(['Irrealistic rotor core outflow area ' num2str(A_r_c,3) ': value expected to be lower than rotor core inflow area ' num2str(area_c,3)])
                           end

                           %% Calculate rotor_out.r_i_c
                           if ((rotor_out.r_o_c)^2 - A_r_c/pi())<=0
                               greenlight_hubdia = false;
                               dimrel_fac_use = dimrel_fac_use*1.01;
                               clear rotor_out
                               break
                           else
                               rotor_out.r_i_c_new     = sqrt((rotor_out.r_o_c)^2 - A_r_c/pi());
                               %disp(['New rotor outflow core inner diameter ' num2str(rotor_out.r_i_c_new,3) '= sqrt(' num2str(rotor_out.r_o_c,3) '^2 - ' num2str(A_r_c,3) '/' num2str(pi(),3) ').'])
                               greenlight_hubdia = true;
                           end

                           %% Exit loop in case of <1% change in core inner radius
                           if abs((rotor_out.r_i_c_new - rotor_out.r_i_c)/rotor_out.r_i_c)<0.01
                               greenlight_c         = true;
                               rotor_out.cp_c       = cp_c;
                               rotor_out.gamma_c    = gamma_c;
                               rotor_out.R_c        = R_c;
                               rotor_out.c_w_c      = Cw_r_out_c;
                           end
                           %% update diameter assumption to match dot(m)_r_o with inlet massflow (re-iterate!)
                           rotor_out.r_i_c     = rotor_out.r_i_c_new;
                       end
                   end
                   if imag(rotor_out.r_i_bp)~=0
                       error(['Bypass rotor outflow inner radius is complex, with an imaginary part of ' num2str(imag(rotor_out.r_i_bp),3) 'i.'])
                   end
                   if imag(rotor_out.r_i_c)~=0
                       error(['Core rotor outflow inner radius is complex, with an imaginary part of ' num2str(imag(rotor_out.r_i_c),3) 'i.'])
                   end
                   
                   
               case 'hub'
                   rotor_out.r_o_c  = r_in_div;
                   rotor_out.r_i_c  = 0.5 * obj.diameter_inflow_i * sqrt(obj.dimrel_fac); % Initial post-rotor core inner radius assumption
                   %% N.B. Iterate from this point!
                   greenlight_c = false;

                   while greenlight_c ~= true
                       %% Find rotor outlet mean diameter
                       rotor_out.r_m_c = 0.5 * (rotor_out.r_i_c + rotor_out.r_o_c);

                       %% Use Lolis (2014) eq. 3.22 to find U_r_in and U_r_out
                       U_r_in_c     = r_m_c * 2 * pi() * obj.RPM/60;
                       U_r_out_c    = rotor_out.r_m_c * 2 * pi() * obj.RPM/60;

                       %% Use Lolis (2014) eq. 3.24 to find Cw_r_o
                       Cw_r_out_c   = ((P_c / mdot_c) + U_r_in_c * station_in.c_w * (station_in.r_mean/r_m_c))/U_r_out_c;

                       %% Find alpha_r_o and C_abs from V_ax and Cw_r_o
                       C_abs_c          = sqrt(station_in.V^2 + Cw_r_out_c^2);
                       alpha_r_out_c 	= atan(Cw_r_out_c/station_in.V); % [rad]

                       %% Use Lolis (2014) eq. 3.7 to find T_r_o (static)
                       gp           = getGasProp(total_c.T, station_in.MassFrac);
                       cp_c         = gp(1);
                       gamma_c      = gp(2);
                       R_c          = gp(3);
                       static_c.T   = total_c.T - (C_abs_c^2/(2 * cp_c));

                       %% Use Lolis (2014) eq. 3.6 to find M_abs
                       M_abs_c     = C_abs_c/sqrt(gamma_c * R_c * static_c.T);
                       
                       %% Use Lolis (2014) eq. 3.12 to find p_r_o (static)
                       static_c.p  = total_c.p / ((1 + ((gamma_c - 1)/2) * M_abs_c^2)^(gamma_c/(gamma_c - 1)));
                       
                       %% Use Lolis (2014) eq. 3.10 to find rho_r_o
                       static_c.rho= static_c.p/(R_c * static_c.T);
                       
                       %% Find post-rotor core flow area A_r_c
                       A_r_c   = mdot_c/(static_c.rho * station_in.V); % Assume constant axial velocity
                       
                       %% Calculate rotor_out.r_o_c
                       rotor_out.r_o_c_new     = sqrt((rotor_out.r_i_c)^2 + A_r_c/pi());
                       
                       %% Exit loop in case of <1% change in core outer radius
                       if abs((rotor_out.r_o_c_new - rotor_out.r_o_c)/rotor_out.r_o_c)<0.01
                           greenlight_c         = true;
                           rotor_out.cp_c       = cp_c;
                           rotor_out.gamma_c    = gamma_c;
                           rotor_out.R_c        = R_c;
                           rotor_out.c_w_c      = Cw_r_out_c;
                       end
                       %% update diameter assumption to match dot(m)_r_o with inlet massflow (re-iterate!)
                       rotor_out.r_o_c     = rotor_out.r_o_c_new;
                   end
                   
                   rotor_out.d_t = obj.diameter_inflow_o * sqrt(obj.dimrel_fac); % Initial post-rotor tip diameter estimation
                   rotor_out.r_i_bp = rotor_out.r_o_c; % Post-rotor bypass inner radius
                   %% N.B. Iterate from this point!
                   greenlight_BP = false;

                   while greenlight_BP ~= true
                       %% Find rotor outlet mean diameter
                       rotor_out.r_m_bp = 0.5 * (0.5 * rotor_out.d_t + rotor_out.r_i_bp);

                       %% Use Lolis (2014) eq. 3.22 to find U_r_in and U_r_out
                       U_r_in_bp    = r_m_bp * 2 * pi() * obj.RPM/60;
                       U_r_out_bp   = rotor_out.r_m_bp * 2 * pi() * obj.RPM/60;

                       %% Use Lolis (2014) eq. 3.24 to find Cw_r_o
                       Cw_r_out_bp = ((P_bp / mdot_bp) + U_r_in_bp * station_in.c_w * (station_in.r_mean/r_m_bp))/U_r_out_bp;

                       %% Find alpha_r_o and C_abs from V_ax and Cw_r_o
                       C_abs_bp         = sqrt(station_in.V^2 + Cw_r_out_bp^2);
                       alpha_r_out_bp   = atan(Cw_r_out_bp/station_in.V); % [rad]

                       %% Use Lolis (2014) eq. 3.7 to find T_r_o (static)
                       gp           = getGasProp(total_bp.T, station_in.MassFrac);
                       cp_bp        = gp(1);
                       gamma_bp     = gp(2);
                       R_bp         = gp(3);
                       static_bp.T  = total_bp.T - (C_abs_bp^2/(2 * cp_bp));

                       %% Use Lolis (2014) eq. 3.6 to find M_abs
                       M_abs_bp     = C_abs_bp/sqrt(gamma_bp * R_bp * static_bp.T);
                       
                       %% Use Lolis (2014) eq. 3.12 to find p_r_o (static)
                       static_bp.p  = total_bp.p / ((1 + ((gamma_bp - 1)/2) * M_abs_bp^2)^(gamma_bp/(gamma_bp - 1)));
                       
                       %% Use Lolis (2014) eq. 3.10 to find rho_r_o
                       static_bp.rho= static_bp.p/(R_bp * static_bp.T);
                       
                       %% Find post-rotor bypass flow area A_r_bp
                       A_r_bp   = mdot_bp/(static_bp.rho * station_in.V); % Assume constant axial velocity
                       
                       %% Calculate rotor_out.r_o_bp
                       rotor_out.r_o_bp_new     = sqrt((0.5*rotor_out.d_t)^2 + A_r_bp/pi());
                       
                       %% Exit loop in case of <1% change in bypass outer radius
                       if abs((rotor_out.r_o_bp_new - (0.5*rotor_out.d_t))/(0.5*rotor_out.d_t))<0.01
                           greenlight_BP = true;
                           rotor_out.cp_bp      = cp_bp;
                           rotor_out.gamma_bp   = gamma_bp;
                           rotor_out.R_bp       = R_bp;
                           rotor_out.c_w_bp     = Cw_r_out_bp;
                       end
                       %% update diameter assumption to match dot(m)_r_o with inlet massflow (re-iterate!)
                       rotor_out.d_t     = 2 * rotor_out.r_o_bp_new;
                       rotor_out.r_o_bp  = rotor_out.r_o_bp_new;
                   end
                   
               
           end
           rotor_out.V = station_in.V; %[m/s] No change in axial velocity over rotor is assumed
       end
        

        
       function [obj] = setAlphaOut(obj, alpha_out_core, alpha_out_bypass)
           if ~isempty(alpha_out_core)
               obj.core_outflow_alpha = alpha_out_core;
           end
           if ~isempty(alpha_out_bypass)
               obj.bypass_outflow_alpha = alpha_out_bypass;
           end
       end
       
       function setBPR(obj, BPR)
           if BPR>= 0
               obj.BPR = BPR;
           end
       end
       
       function setFPR(obj, PRC, PRD)
           if PRC>= 1
               obj.PRC = PRC;
           end
           if FPRD>= 1
               obj.PRD = PRD;
           end
       end
       
       
   end
    
end
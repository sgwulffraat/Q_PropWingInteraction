classdef Axcompressorstage < Aerocomponent
    %-----------------------
    % N.B. Degree of Reaction (Lambda) calculation goes wrong! Temporary
    % fix implemented.
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-03-14
    % halbemulder@gmail.com
    %-----------------------
    % 2017-03-17 - Added aerocalc debug print statements
    % 2017-03-14 - Several updates and bugfixing
    % 2017-03-10 - Started on new aerocalc method due to talk with Dr. Pini
    % 2017-03-02 - Last documented version
    properties
        RPM;        % Component RPM (possibly obselete if available from Shaft?)
        rpm_lim;    % Limit RPM
        power;      % Component power consumption
        diameter_inflow_i=1.1;  % inflow inner diameter
        diameter_inflow_o=1.4;  % inflow outer diameter
        diameter_outflow_i=0.95;     % outflow inner diameter
        diameter_outflow_o=1.05;     % outflow outer diameter
        % Possibly add intermediate (between stator and rotor) diameters
        HT_ratio;   % hub-to-tip ratio for stage  
        solidity_s;
        solidity_r;
        Nbladestat;
        Nbladerot;
        Shaft;
        disctype; % compFan, compSteel or compTi
        V; % AXIAL velocity
        alpha_in_s;
        alpha_out_s;
        beta_in_r;
        beta_out_r;
        alpha_in_r;
        alpha_out_r;
        AR=3;
        rotordisk;
        rotorblade;
        statorblade;
        K=0.120;  % Blade volume factor (0.055 for fan blades, 0.120 for compressor blades (default) and 0.120+0.4*HT_ratio for HT_ratio>0.8
        TR=0.55; % Blade taper ratio, defaults to 0.55 (GTT ed 6, pg346)
        sigma_bp;
        type;
        station_in_ident;
        station_out_ident;
        PR;
        flow_object;
        efficiency;
        mdot_bleed;
        matdensity = 8050; %Material density in kg/m^3 N.B. currently hardcoded steel density (8050) of dubious source. 
        lambda;     % Work done factor
        firststage;     % Boolean to indicate whether the stage is the first of the compressor
        laststage;      % Boolean to indicate whether the stage is the last of the compressor
        M_limit=1.5;    % Maximum allowable tip Mach number, based on GasTurbine Theory, 6th ed., pag 195
%         deHallerCrit=0.69;  % Minimum allowable De Haller number, based on GasTurbine Theory, 6th ed., pag 197
        deHallerCrit=0.72;  % Minimum allowable De Haller number, based on usually used value
        Lambda;     % Degree of reaction
%         diameters;
        p_max;              % [Pa] Maximum total pressure within component
        alpha_out;          % [rad] Prescribed outflow angle
%         phi_min = 0.4;      % [-] Minimum flow coefficient value, Turbomachinery lecture 7 slide 4
        phi_min = 0.3;      % [-] Minimum flow coefficient value, Farokhi pg 628
%         phi_max = 1.1;      % [-] Maximum flow coefficient value, Turbomachinery lecture 7 slide 4
        phi_max = 0.9;      % [-] Maximum flow coefficient value, Farokhi pg 628
        r_m_in_req = [];    % [m] Required mean inflow radius
        r_m_out_req = [];   % [m] Required mean outflow radius
        V_ax_in_req = [];   % [m/s] Required inflow axial velocity
        V_ax_out_req = [];  % [m/s] Required outflow axial velocity
        igv = [];           % Container for inlet guide vane object, empty if not present
        duct_in = [];       % Container for inlet correction duct object, empty if not present
        D_shaft=[];
    end
    
    methods
        function obj = Axcompressorstage(name, Flow, Shaft, type, station_in_ident, station_out_ident, PR, efficiency, V, material, ~, lambda, firststage, laststage, Lambda)
            obj@Aerocomponent(name,Flow);
            obj.Shaft = Shaft;
            obj.type = type;
            obj.station_in_ident = station_in_ident;
            obj.station_out_ident = station_out_ident;
            obj.PR = PR;
            obj.efficiency = efficiency;
            obj.V = V;
            obj.material = material;
            obj.lambda = lambda;
            obj.firststage  = firststage;
            obj.laststage   = laststage;
            obj.Lambda = Lambda;
            
            switch obj.type
                case 'fan'
                    obj.AR=10;      % Arbitrary values from TLAR-method, need improvement!
                case 'compressor'
                    obj.AR=4;       % Arbitrary values from TLAR-method, need improvement!
            end
            

            %% Build stage
            obj=buildstage(obj);

        end
        
        function obj = buildstage(obj)
            %% Determine K based on stage type
            if strcmp(obj.type, 'fan')
                obj.K=0.055;
                obj.disctype = 'compFan';
            elseif strcmp(obj.type, 'compressor')
                if obj.HT_ratio <= 0.8
                    obj.K=0.120;
                else
                    obj.K=0.120+0.04*(obj.HT_ratio-0.8); % Source: OnatKlees1979 eq. 4
                end
                obj.disctype = 'compSteel'; % Disc currently hardcoded as steel
            end
            
            %% Determine blade angles
            
            
            %% Build blades
            obj=buildblades(obj);
            
            %% Estimate stator solidity and Blade number
            if ~isempty(obj.V) && ~isempty(obj.alpha_in_s) && ~isempty(obj.alpha_out_s)
                % Assume DF=0.45
                DF=0.45;
                obj.solidity_s = 1/((DF - 1 + cos(obj.alpha_in_s)/cos(obj.alpha_out_s))* 2 / cos(obj.alpha_in_s) / (tan(obj.alpha_in_s) - tan(obj.alpha_out_s))); % Based on Dixon & Hall, 2014, Eq. 5.18

            else
                %disp(['Solidity of ' obj.name ' stator not calculated correctly due to lack of angle information.'])
                obj.solidity_s = 1;
            end
            if obj.solidity_s <= 0
                warning(['Solidity of ' obj.name ' stator irrealistically low, sigma_s=' num2str(obj.solidity_s) ', inflow angle alpha_2=' num2str(obj.alpha_in_s)  ', outflow angle alpha_3=' num2str(obj.alpha_out_s)])
            end
            obj.Nbladestat  = ceil((pi() * obj.statorblade.diameter_i*obj.solidity_s/obj.statorblade.chord));

            
            %% Estimate rotor solidity and Blade number
            if ~isempty(obj.V) && ~isempty(obj.beta_in_r) && ~isempty(obj.beta_out_r)
                % Assume DF=0.45
                DF=0.45;
                obj.solidity_r = 1/((DF - 1 + ((obj.V / cos(obj.beta_out_r))/(obj.V / cos(obj.beta_in_r)))) * 2 * (obj.V / cos(obj.beta_in_r)) / abs(obj.V * (tan(obj.alpha_out_r) - tan(obj.alpha_in_r)))); % Based on Dixon & Hall, 2014, Eq. 5.18

            else
                %disp(['Solidity of ' obj.name ' rotor not calculated correctly due to lack of angle information.'])
                obj.solidity_r = 1;

            end
            if obj.solidity_r <= 0
                warning(['Solidity of ' obj.name ' rotor irrealistically low, sigma_r=' num2str(obj.solidity_r) ', relative inflow angle beta_1=' num2str(obj.beta_in_r)  ', relative outflow angle beta_2=' num2str(obj.beta_out_r)])
            end
            obj.Nbladerot   = ceil(pi() * obj.rotorblade.diameter_i*obj.solidity_r/obj.rotorblade.chord);

            
            
            %% Set rotor HT-ratio
            obj.HT_ratio = obj.diameter_inflow_i/obj.diameter_inflow_o;
            
            %% Calculate Blade pull stress
            tipspeed = (obj.RPM/(60))*0.5*(obj.diameter_inflow_o+obj.diameter_outflow_o); % N.B. Not actual tip speed, missing a factor pi, value according to Onat & Klees 1979
            obj.sigma_bp = (12*obj.rotorblade.density * tipspeed^2 / (obj.g * obj.TR)) * ((1-obj.HT_ratio^2)*0.5 + ((obj.TR-1)/12)*(1-obj.HT_ratio)*(1+3*obj.HT_ratio)); % eq 7 source Onat & Klees
            %% Create disc
            obj.rotordisk = Disk([obj.name ' rotor disk'], obj.Shaft, obj.disctype, obj.RPM, obj.sigma_bp, obj.rotorblade.diameter_i, obj.material); % Use same material as blades
        end
        
        function obj = buildblades(obj)
            %% Determine diameters (assuming linear change in diameter)
                diameter_avg_i=0.5*(obj.diameter_inflow_i + obj.diameter_outflow_i);
                diameter_avg_o=0.5*(obj.diameter_inflow_o + obj.diameter_outflow_o);
                diameter_rot_i=0.5*(obj.diameter_inflow_i + diameter_avg_i);
                diameter_rot_o=0.5*(obj.diameter_inflow_o + diameter_avg_o);
                diameter_stat_i=0.5*(obj.diameter_outflow_i + diameter_avg_i);
                diameter_stat_o=0.5*(obj.diameter_outflow_o + diameter_avg_o);
            
            
            
            %% Create stator Blade
            obj.statorblade = Blade([obj.name ' stator blade'], diameter_stat_i , diameter_stat_o, obj.AR, obj.K, obj.material);
            
            %% Create rotor Blade
            obj.rotorblade = Blade([obj.name ' rotor blade'], diameter_rot_i , diameter_rot_o, obj.AR, obj.K, obj.material);
            
            %% Calculate stage length
            obj.length = obj.rotorblade.length + obj.statorblade.length;
            
            
        end
        
        function mymass = getmass(obj)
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
            t_pres_comp = obj.p_max * max(obj.diameter_inflow_o, obj.diameter_outflow_o) /(2 * obj.sigma_yield);
            if t_pres_comp < t_min
                t_pres = t_min;
            else
                t_pres = t_pres_comp;
            end


            %% Determine thickness for blade containment criterion (blade containment must be ensured for both fan, compressor and turbine blades acc to CS/E.810)
            getmass(obj.rotorblade);
            getmass(obj.statorblade);
            E_kin = 0.5 * obj.rotorblade.mass * (mean([obj.rotorblade.diameter_i, obj.rotorblade.diameter_o]) * pi() * obj.RPM/60)^2; % assuming blade kinetic energy given by 1/2*m*V^2, with V the mean rotor blade rotational velocity
            t_cont_mat = (0.4 * E_kin * obj.E_mod)/((obj.sigma_yield)^2 * obj.rotorblade.h_blade * obj.rotorblade.chord); % Lolis et al Eq. 3.83, cited as coming from S. Bretschneider, F. Rothe, M.G. Rose, and S. Staudacher. Compressor casing preliminary design based on features. In Proceedings of ASME Turbo Expo, volume 5, pages 1{9. ASME, 2008.

            if t_cont_mat >= t_pres %% if containment thickness exceeds pressure thickness
                if t_cont_mat > t_switch %% if containment thickness for set material exceeds the threshold thickness
                    t_used = 'kevlar'; % Assume kevlar reinforcement lining (source: Lolis2014 sec 3.3.6.4)
                    t_cont_kev = (0.4 * E_kin * E_mod_kev)/((sigma_kev)^2 * obj.rotorblade.h_blade * obj.rotorblade.chord); % Lolis et al Eq. 3.83, cited as coming from S. Bretschneider, F. Rothe, M.G. Rose, and S. Staudacher. Compressor casing preliminary design based on features. In Proceedings of ASME Turbo Expo, volume 5, pages 1{9. ASME, 2008.
                    m_case_r = pi()*max(obj.diameter_inflow_o, obj.diameter_outflow_o)*obj.rotorblade.length*(t_pres*obj.matdensity + t_cont_kev * rho_kev); % eq. source Onat & Klees
                else
                    t_used = 'material';
                    m_case_r = pi()*max(obj.diameter_inflow_o, obj.diameter_outflow_o)*obj.rotorblade.length*t_cont_mat*obj.matdensity; % eq. source Onat & Klees
                end
            else
                t_used = 'pressure';
                m_case_r = pi()*max(obj.diameter_inflow_o, obj.diameter_outflow_o)*obj.rotorblade.length*t_pres*obj.matdensity; % eq. source Onat & Klees
            end

            m_case_s = pi()*max([obj.diameter_inflow_o, obj.diameter_outflow_o])*obj.statorblade.length*t_pres*obj.matdensity; % eq. source Onat & Klees
            m_case = m_case_s + m_case_r;
            
            
            mymass = getmass(obj.rotordisk) ...
                + obj.Nbladestat * getmass(obj.statorblade)...
                + obj.Nbladerot * getmass(obj.rotorblade)...
                + m_couplinghardware...
                + m_case;
            obj.mass=mymass;
            

            
           
            %% Add contributions of duct and/or IGV
            if ~isempty(obj.duct_in)
                getmass(obj.duct_in);
                obj.mass = obj.mass + obj.duct_in.mass;
                mymass = obj.mass;
            end
            if ~isempty(obj.igv)
                getmass(obj.igv);
                obj.mass = obj.mass + obj.igv.mass;
                mymass = obj.mass;
            end
        end
        
        function obj = rotorcalc_Pini_phi(obj, flow_object, alpha_in_act)
            %% Performs calculation of the rotor section of the stage according to the method layed out by Pini (2017), supplemented with equations from Farokhi (2014)
            
            
            %% Check whether IGV and/or inflow duct was previously present
            if isempty(obj.igv)
                igv_prev        = false;
            else
                igv_prev        = true;
            end
            if isempty(obj.duct_in)
                duct_in_prev    = false;
            else
                duct_in_prev    = true;
            end
            
            %% Load inflow & outflow station, IGV and/or duct outflow stations if applicable
            station_in  = [];
            station_out = [];
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in_ident
                    station_in   = flow_object.stations(i);
                elseif flow_object.stations(i).number == obj.station_out_ident
                    station_out  = flow_object.stations(i);
                elseif igv_prev == true && flow_object.stations(i).number == obj.igv.station_out_ident
                    station_out_igv     = flow_object.stations(i);
                elseif duct_in_prev == true && flow_object.stations(i).number == obj.duct_in.station_out
                    station_out_duct    = flow_object.stations(i);
                end
            end
            
            %% Set degree of reaction to default 0.5 if unset or 0
            if isempty(obj.Lambda) || obj.Lambda == 0
                obj.Lambda = 0.5;
            end
            
            if nargin<=2
                alpha_in_act    = [];
                if nargin<2
                    error(['Too few input arguments for ' obj.name ' rotor calculation.']);
                end                    
            end
            
            if isempty(obj.r_m_out_req)
                r_m_out     = station_in.r_mean;
            else
                r_m_out     = obj.r_m_out_req;
            end

            
            %% Find U_mean (assume constant r_mean over rotor), phi_mean
            U_mean      = station_in.r_mean * (obj.RPM/60) * 2 * pi();
            phi_mean    = station_in.V/U_mean;

            
            %% Check U_mean within bounds
            U_max   = 550;  % [m/s] Farokhi  pg.628
            if U_mean > U_max
                U_mean          = U_max;
                obj.r_m_in_req  = U_mean/((obj.RPM/60) * 2 * pi());     % [m] Updated required mean rotor radius
                phi_mean        = station_in.V/U_mean;
            end
            
            %% Check phi_mean within bounds
            if phi_mean < obj.phi_min || phi_mean > obj.phi_max
                %% if not: set phi_mean to value of violating boundary and recalc r_mean_in
                if phi_mean < obj.phi_min
                    phi_mean    = obj.phi_min;  % Set flow coefficient to minimum allowable value
                elseif phi_mean > obj.phi_max
                    phi_mean    = obj.phi_max;  % Set flow coefficient to maximum allowable value
                end
                %% Re-calculate U_mean and r_mean
                U_mean          = station_in.V / phi_mean;           % [m/s] Updated mean radius rotational velocity
                obj.r_m_in_req  = U_mean/((obj.RPM/60) * 2 * pi());     % [m] Updated required mean rotor radius
                
            else
                obj.r_m_in_req  = []; 
            end
            
            %% While DeHaller is not met
            DH_check        = false;
            DH_override     = false;
            V_ax_in_use = station_in.V;
            obj.V_ax_in_req     = []; % Initially assume no axial velocity modification is required
            r_hub               = station_in.r_hub;     % [m] Initial value for inflow hub radius
            while DH_check ~= true
                %% Compute DeltaCw_rot, alpha_in
                DeltaCw_rot     = obj.lambda * U_mean;
                
                if isempty(alpha_in_act) && DH_override == false
                    obj.alpha_in_r  = atan2(-obj.Lambda - 0.25*obj.lambda + 1, phi_mean);

                elseif DH_override == false
                    obj.alpha_in_r  = alpha_in_act;
                    obj.Lambda      = - phi_mean * tan(obj.alpha_in_r) - 0.25*obj.lambda + 1;

                end
                %% Compute other pre- and post-rotor velocities, angles
                Cw_1            = V_ax_in_use * tan(obj.alpha_in_r);
                Ww_1            = Cw_1 - U_mean;
                if ~isreal(Cw_1)
                    error(['Non-real  value of Cw_1=' num2str(Cw_1,3) ' found. Used values in computing this value: V_ax_in_use= ' num2str(V_ax_in_use,3) ' and inflow angle alpha_in_r=' num2str(obj.alpha_in_r,3) 'rad = ' num2str(deg2rad(obj.alpha_in_r),3) 'deg.']);
                end
                if ~isreal(V_ax_in_use)
                    error(['Non-real  value of V_ax_in_use= ' num2str(V_ax_in_use,3) ' found.']);
                end
                obj.beta_in_r   = atan2(Ww_1,V_ax_in_use);
                V_abs_1         = sqrt(V_ax_in_use^2 + Cw_1^2);
                V_rel_1         = sqrt(V_ax_in_use^2 + Ww_1^2);
                M_rel_1         = V_rel_1/station_in.a;         % [-] Inflow relative Mach number
                Cw_2            = Cw_1 + DeltaCw_rot;
                Ww_2            = Cw_2 - U_mean;
                obj.beta_out_r  = atan2(Ww_2,V_ax_in_use);
                obj.alpha_out_r = atan2(Cw_2,V_ax_in_use);
                obj.alpha_in_s  = obj.alpha_out_r;
                V_abs_2         = sqrt(V_ax_in_use^2 + Cw_2^2);
                V_rel_2         = sqrt(V_ax_in_use^2 + Ww_2^2);

                
                
                %% Check De Haller criterion
                if V_rel_2/V_rel_1 >= obj.deHallerCrit && ((isempty(obj.D_shaft) && r_hub >=0) || (~isempty(obj.D_shaft) && r_hub >= 0.5*obj.D_shaft))

                    DH_check    = true;
                else %% If not met: update work coefficient lambda
                    DH_check    = false;
                    
                    

                    %% Store original DH error and mean inflow radius
                    DH_err_orig     = (V_rel_2/V_rel_1) - obj.deHallerCrit;
                    if ~isempty(obj.r_m_in_req)
                        r_mean_orig     = obj.r_m_in_req;
                    else
                        r_mean_orig     = station_in.r_mean;
                    end
                    
                    %% Try for shifted r_mean
                    r_mean_new      = r_mean_orig * 0.1;
                    U_mean_new      = r_mean_new * (obj.RPM/60) * 2 * pi();
                    phi_mean_new    = V_ax_in_use/U_mean_new;
                    DeltaCw_rot_new = obj.lambda * U_mean_new;
                    if isempty(alpha_in_act) && DH_override == false
                        alpha_in_r_new  = atan2(-obj.Lambda - 0.25*obj.lambda + 1, phi_mean_new);
                    elseif DH_override == false
                        alpha_in_r_new  = alpha_in_act;
                        Lambda_new      = - phi_mean_new * tan(obj.alpha_in_r) - 0.25*obj.lambda + 1;
                    end
                    Cw_1            = V_ax_in_use * tan(alpha_in_r_new);
                    Ww_1            = Cw_1 - U_mean_new;
                    V_abs_1         = sqrt(V_ax_in_use^2 + Cw_1^2);
                    V_rel_1         = sqrt(V_ax_in_use^2 + Ww_1^2);
                    M_rel_1         = V_rel_1/station_in.a;         % [-] Inflow relative Mach number
                    Cw_2            = Cw_1 + DeltaCw_rot_new;
                    Ww_2            = Cw_2 - U_mean_new;
                    V_abs_2         = sqrt(V_ax_in_use^2 + Cw_2^2);
                    V_rel_2         = sqrt(V_ax_in_use^2 + Ww_2^2);
                    
                    %% Find new DH error and slope
                    DH_err_new      = (V_rel_2/V_rel_1) - obj.deHallerCrit;
                    slope           = (DH_err_new - DH_err_orig)/(r_mean_new - r_mean_orig);
                    
                    %% Set new attempt r_mean to correct to DH=0.75
                    delta_r_m       = ((DH_err_orig-0.03) / slope);
                    delta_r_m(abs(delta_r_m)>0.5*r_mean_orig)   = 0.5*r_mean_orig * delta_r_m/abs(delta_r_m);
                    obj.r_m_in_req  = r_mean_orig - delta_r_m;
                    obj.r_m_in_req(obj.r_m_in_req <=0) = 0.1 * r_mean_orig;     % [m] Set required mean inflow radius to 10% of original value if NR-estimate comes out negative
                    if ~isreal(obj.r_m_in_req)
                        obj.r_m_in_req = real(obj.r_m_in_req);     % [m] Set required mean inflow radius to 10% of original value if NR-estimate comes out negative
                    end
                    U_mean          = obj.r_m_in_req * (obj.RPM/60) * 2 * pi();
                    phi_mean        = V_ax_in_use/U_mean;
                    

                    
                    %% Calculate resulting inflow hub radius
                    V_abs_use   = sqrt(V_ax_in_use^2 + Cw_1^2);
                    T_in_use    = station_in.total.T - (0.5 * V_abs_use^(2) / station_in.cp);
                    a_use       = sqrt(station_in.gamma * station_in.R * T_in_use);
                    M_use       = V_abs_use/a_use;
                    p_use       = station_in.total.p / ((1 + 0.5 * (station_in.gamma - 1) * M_use^2)^(station_in.gamma/(station_in.gamma-1)));
                    rho_in_use  = p_use / (station_in.R * T_in_use);
                    area_in_use = station_in.mdot/(rho_in_use * V_ax_in_use);
                    t_ann       = area_in_use / (2*pi()*abs(obj.r_m_in_req));
                    r_hub       = obj.r_m_in_req - 0.5*t_ann;
                    if ~isreal(V_abs_use)
                        error(['Non-real value of inflow aboslute velocity ' num2str(V_abs_use,3) '[m/s] found, axial velocity was ' num2str(V_ax_in_use,3) '[m/s], Cw=' num2str(Cw_1,3) '[m/s].']);
                    end
                    if ~isreal(T_in_use)
                        error(['Non-real value of static temperature ' num2str(T_in_use,3) '[K] found, total temperature was ' num2str(station_in.total.T,3) '[K], V_abs=' num2str(V_abs_use,3) '[m/s], cp=' num2str(station_in.cp,3) '[-].']);
                    elseif T_in_use < 0
                        error(['Negative value of static temperature ' num2str(T_in_use,3) '[K] found, total temperature was ' num2str(station_in.total.T,3) '[K], V_abs=' num2str(V_abs_use,3) '[m/s], cp=' num2str(station_in.cp,3) '[-].']);
                    end
                    if ~isreal(a_use)
                        error(['Non-real value of sonic velocity ' num2str(a_use,3) '[m/s] found, static temperature was ' num2str(T_in_use,3) '[K], gamma=' num2str(station_in.gamma,3) '[-].']);
                    end
                    if ~isreal(M_use)
                        error(['Non-real value of Mach ' num2str(M_use,3) '[-] found, sonic velocity was ' num2str(a_use,3) '[m/s], absolute velocity used =' num2str(V_abs_use,3) '[m/s].']);
                    end
                    if ~isreal(p_use)
                        error(['Non-real value of pressure ' num2str(p_use,3) '[Pa] found, total pressure was ' num2str(station_in.total.p,3) '[Pa], gamma=' num2str(station_in.gamma,3) '[-], Mach number ' num2str(M_use,3) '[-].']);
                    end
                    if ~isreal(rho_in_use)
                        error(['Non-real value of inflow density ' num2str(rho_in_use,3) '[kg-m^3] found, pressure was ' num2str(p_use,3) '[Pa], static temperature ' num2str(T_in_use,3) '[K], gas constant R°' num2str(station_in.R,3) '.']);
                    end
                    if ~isreal(area_in_use)
                        error(['Non-real value of annulus area ' num2str(area_in_use,3) '[m^2] found, density was ' num2str(rho_in_use,3) '[kg/m^3], axial velocity ' num2str(V_ax_in_use,3) '[m-s], massflow rate ' num2str(station_in.mdot,3) '[kg/s].']);
                    end
                    if ~isreal(t_ann)
                        error(['Non-real value of annulus thickness= ' num2str(t_ann,3) '[m] found. Annulus area ' num2str(area_in_use,3) '[m^2], Mean radius value was ' num2str(obj.r_m_in_req,3) '[m].']);
                    end
                    if ~isreal(r_hub)
                        error(['Non-real value of hub radius= ' num2str(r_hub,3) '[m] found. Mean radius value was ' num2str(obj.r_m_in_req,3) '[m], guesstimated annulus thickness ' num2str(t_ann,3) '[m].']);
                    end

                    if (isempty(obj.D_shaft) && (obj.r_m_in_req <= 0 || r_hub < 0)) || (~isempty(obj.D_shaft) && (obj.r_m_in_req <= 0.5*obj.D_shaft || r_hub < 0.5*obj.D_shaft))
                        %% Reset required mean inflow radius
                        obj.r_m_in_req  = [];
                        U_mean          = station_in.r_mean * (obj.RPM/60) * 2 * pi();
                        %% Increase axial inflow velocity
                        V_fac           = 1.05;
                        obj.V_ax_in_req = V_fac * V_ax_in_use;
                        V_ax_in_use     = obj.V_ax_in_req;
                        phi_mean        = V_ax_in_use/U_mean;
                        
                        
                    end
                end
                    
            end
            
            %% Add, modify or remove IGV's and duct as required
            if (~isempty(obj.V_ax_in_req) && obj.V_ax_in_req ~= station_in.V) || (~isempty(obj.r_m_in_req) && obj.r_m_in_req ~= station_in.r_mean)
                duct_in_req = true;
            else
                duct_in_req = false;
            end
            
            igv_req     = false; % As no inflow angle requirements are set
            
            if duct_in_req == true
                if obj.station_out_ident ~= 100*obj.station_in_ident+1
                    duct_outflow_nr    = 100*obj.station_in_ident+1;
                else
                    duct_outflow_nr    = 10000*obj.station_in_ident+1;
                end
            end
            
            if igv_req == true && duct_in_req == false
                if obj.station_out_ident ~= 100*obj.station_in_ident+1
                    igv_outflow_nr    = 100*obj.station_in_ident+1;
                else
                    igv_outflow_nr    = 10000*obj.station_in_ident+1;
                end
            elseif igv_req == true && duct_in_req == true
                igv_outflow_nr      = duct_outflow_nr + 1;
            end
            
            if duct_in_req == true
                if duct_in_prev == false
                    %% Create inflow duct
                    obj.duct_in     = Duct([obj.name ' inflow correction duct'], obj.Flow, obj.station_in_ident, duct_outflow_nr, 1);
                end
                %% Update inflow duct
                setrmout(obj.duct_in, obj.r_m_in_req);
                setVout(obj.duct_in, obj.V_ax_in_req);
                aerocalc(obj.duct_in, flow_object);
            elseif duct_in_req == false && ~isempty(obj.duct_in)
                %% Remove duct object as well as orphaned station
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.duct_in.station_out
                        flow_object.stations(i) = [];   % Delete station
                        break
                    end
                end
                obj.duct_in     = [];
            end
            
            if igv_req == true
                if igv_prev == false
                    %% Create inlet guide vane object
                end
                %% Update inlet guide vane object
                error('Compressorstage IGV vanes not yet supported')
            elseif igv_req == false && igv_prev == true
                %% Remove igv object as well as orphaned station
                error('Compressorstage IGV vanes not yet supported')
            end
            
            
            
            %% Calculate DeltaTt, total outflow temperature, pressure
            Tt_2    = station_in.total.T + (U_mean * Cw_2 - U_mean * Cw_1 )/station_in.cp;     % [K] Post-rotor total temperature (Euler equation, Farokhi2014, Eq. 8.23)
            T_2     = Tt_2 - V_abs_2^2/(2*station_in.cp);                                   % [K] Post-rotor static temperature
            TR      = Tt_2/station_in.total.T;                                              % [-] Rotor total temperature ratio
            n       = 1/obj.efficiency*((station_in.gamma-1)/station_in.gamma);             % Gas Turbine Theory Eq. 2.15
            obj.PR  = TR^(1/n);
            pt_2    = station_in.total.p * obj.PR;
            
            
            
            
            %% Calculate rotor solidity according to Lieblein's criterion
            DF_r    = 0.45;     % Assume Diffusion Factor of 0.45
            obj.solidity_r  = abs(cos(obj.beta_in_r) * (tan(obj.beta_in_r) - tan(obj.beta_out_r))/(2 * (DF_r - 1 + cos(obj.beta_in_r)/cos(obj.beta_out_r))));    % [-] Lieblein's criterion (Source: Turbomachinery slides L8S14)



            %% Create and calculate rotor blade
            tc_rats_rot         = [0.1, 0.03];  % [-] Default t/c ratios for hub and tip
            Re_min              = 300000;       % [-] Minimum Reynolds number over a blade (Farokhi2014, pg 6.22)
            Re_typ              = 500000;       % [-] Typical Reynolds number over a blade (Farokhi2014, pg 628)
            lambda_sutherland   = 1.512041288 * 10^(-6);
            mu_0                = 1.7894*10^(-5); % Reference viscosity for air according to VosFarokhi2015
            T_0                 = 288.16; % Reference temperature for air according to VosFarokhi2015
            C                   = 120; % Sutherland's constant (air)
            S                   = 110; % Sutherland's constant (air) according to VosFarokhi2015
            mu_in               = mu_0 * (station_in.static.T/T_0)^(3/2) *(T_0+S)/(station_in.static.T + S); %Sutherland's equation according to VosFarokhi
            nu_in               = mu_in/station_in.rho;     % [m^2/s] Kinematic viscosity at cruise altitude
            if isempty(obj.r_m_in_req)
                r_mean_rot  = station_in.r_mean;
            else
                r_mean_rot  = obj.r_m_in_req;
            end
            

            
            %% Calculate rotor blade
            obj.rotorblade  = aerocalc_comp_Farokhi(obj.rotorblade, (station_in.r_tip - station_in.r_hub), r_mean_rot, tc_rats_rot, obj.solidity_r, Re_typ, nu_in, M_rel_1, V_rel_1, obj.beta_in_r, obj.beta_out_r);
            
            %% Set rotor HT-ratio
            obj.HT_ratio = obj.diameter_inflow_i/obj.diameter_inflow_o;
            
            %% Update rotor blade pull stress and RPM
            tipspeed = (obj.RPM/(60))*0.25*(obj.diameter_inflow_o+obj.diameter_outflow_o); % N.B. Not actual tip speed, missing a factor 2*pi, value according to Onat & Klees 1979
            obj.sigma_bp = (12*obj.rotorblade.density * tipspeed^2 / (obj.g * obj.TR)) * ((1-obj.HT_ratio^2)*0.5 + ((obj.TR-1)/12)*(1-obj.HT_ratio)*(1+3*obj.HT_ratio)); % eq source Onat & Klees
            
            updateRPM(obj.rotordisk, obj.RPM);
            updateBladePull(obj.rotordisk, obj.sigma_bp);
            updateCax(obj.rotordisk, obj.rotorblade.length/(1+obj.rotorblade.chordclearance));
                
            
            
            
            
            %% Assume no total properties change over stator
            total_3.T   = Tt_2;
            total_3.p   = pt_2;
            
            %% Calculate rotor (stage) power
            obj.power   = station_in.cp * station_in.mdot *(Tt_2 - station_in.total.T);

            
            %% Write total properties to outflow station
            if ~isempty(station_out)
                %% Update outflow station object
                updateStation(station_out, ['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, station_in.mdot, station_in.V);
                
            else
                %% Create outflow station object
                station_out = Station(['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, station_in.mdot);
                updateV(station_out, station_in.V);
                flow_object.stations = [flow_object.stations, station_out];
            end
            updateMassFrac(station_out, station_in.MassFrac);
            updatermean(station_out, r_mean_rot);

            %% Update stage length
            obj.length  = obj.statorblade.length + obj.rotorblade.length;
            if ~isempty(obj.igv)
                obj.length  = obj.length + obj.igv.length;
            end
            if ~isempty(obj.duct_in)
                obj.length  = obj.length + obj.duct_in.length;
            end
            updatexloc(station_out, station_in.x_loc + obj.length);
            
            %% Calculate RPM limit based on rotor tip Mach number
            V_lim_rotor     = obj.M_limit * station_in.a;                               % Calculate local limit velocity based on M_limit
            V_rot_lim_rotor = sqrt(V_lim_rotor^2 - station_in.V^2);                     % Determine rotational limit velocity component
            if ~isempty(obj.r_m_in_req)
                r_tip_in    = obj.r_m_in_req + 0.5*station_in.area/(2*pi()*obj.r_m_in_req);
            else
                r_tip_in    = station_in.r_tip;
            end
            obj.rpm_lim     = 60 * V_rot_lim_rotor / (2 * pi() * r_tip_in);     % Determine limit RPM
            
        end
        
        function obj = statorcalc_Pini_phi(obj, flow_object, flow_object_bleed) 
            %% Performs calculation of the stator section of the stage according to the method layed out by Pini (2017), supplemented with equations from Farokhi (2014)
            
            
            
            %% Load inflow and outflow stations
            station_in  = [];
            station_out = [];
            if ~isempty(obj.igv)
                inflow_station_ident = obj.igv.station_out;
            elseif ~isempty(obj.duct_in)
                inflow_station_ident = obj.duct_in.station_out;
            else
                inflow_station_ident = obj.station_in_ident;
            end
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == inflow_station_ident
                    station_in   = flow_object.stations(i);
                elseif flow_object.stations(i).number == obj.station_out_ident
                    station_out  = flow_object.stations(i);
                end
            end
            station_bleed=[];
            for i=1:length(flow_object_bleed.stations)
                if flow_object_bleed.stations(i).number == obj.station_out_ident
                    station_bleed = flow_object_bleed.stations(i);
                end
            end
            
            %% Estimate post-rotor & post-stator dimensions
            if ~isempty(obj.r_m_out_req) && isempty(obj.r_m_in_req)
                if obj.r_m_out_req >= station_in.r_hub && obj.r_m_out_req <= station_in.r_tip
                    r_m_3   = obj.r_m_out_req;
                elseif obj.r_m_out_req < station_in.r_hub
                    r_m_3   = station_in.r_hub;
                elseif obj.r_m_out_req > station_in.r_tip
                    r_m_3   = station_in.r_tip;
                end
            elseif isempty(station_out) || isempty(station_out.r_mean) || station_out.r_mean == 0
                r_m_3   = station_in.r_mean;   % [m] Estimate of mean outflow radius
            else
                r_m_3   = station_out.r_mean;   % [m] If outflow r_mean is available from previous computation, use this as guess
            end

            if isempty(obj.r_m_in_req)
                r_m_1   = station_in.r_mean;
            else
                r_m_1   = obj.r_m_in_req;
            end
            r_m_2 = r_m_1;
            
            if isempty(obj.alpha_out)
                obj.alpha_out_s     = obj.alpha_in_r;       % [rad] Assume repeating stage design (alpha_out = alpha_in)
            else
                obj.alpha_out_s     = obj.alpha_out;    % [rad] Set to required outflow angle
            end


            
            %% Estimate pre- and post-rotor velocities
            U_mean  = (obj.RPM/60)*2*pi()*station_in.r_mean;    % [m/s] Rotor inflow mean rotational velocity
            V_1     = station_in.V;      % [m/s] Rotor inflow axial velocity
            V_2     = station_in.V;      % [m/s] Rotor outflow axial velocity
            
            %% Calculate flow coefficient
            phi_2   = V_2/U_mean;
            
            
            %% Find pre- and post-rotor velocities
            c_w_1   = V_1 * tan(obj.alpha_in_r);    % [m/s] Absolute rotor inflow whirl velocity component
            w_w_1   = V_1 * tan(obj.beta_in_r);     % [m/s] Relative rotor inflow whirl velocity component
            V_abs_1 = sqrt(V_1^2 + c_w_1^2);        % [m/s] Absolute rotor inflow velocity
            V_rel_1 = sqrt(V_1^2 + w_w_1^2);        % [m/s] Relative rotor inflow velocity
            M_rel_1 = V_rel_1/station_in.a;         % [-] Inflow relative Mach number
            c_w_2   = V_2 * tan(obj.alpha_out_r);   % [m/s] Absolute rotor outflow whirl velocity component
            w_w_2   = V_2 * tan(obj.beta_out_r);    % [m/s] Relative rotor outflow whirl velocity component
            V_abs_2 = sqrt(V_2^2 + c_w_2^2);        % [m/s] Absolute rotor outflow velocity
            V_rel_2 = sqrt(V_2^2 + w_w_2^2);        % [m/s] Relative rotor outflow velocity
            
            %% Calculate post-rotor properties
            Tt_2    = station_in.total.T + (U_mean * V_2 * tan(obj.alpha_out_r) - U_mean *V_1 *tan(obj.alpha_in_r) )/station_in.cp;  % [K] Post-rotor total temperature (Euler equation, Farokhi2014, Eq. 8.23)
            T_2     = Tt_2 - V_abs_2^2/(2*station_in.cp);                           % [K] Post-rotor static temperature
            TR      = Tt_2/station_in.total.T;                                      % [-] Rotor total temperature ratio
            n       = 1/obj.efficiency*((station_in.gamma-1)/station_in.gamma);     % [-] Gas Turbine Theory Eq. 2.15
            obj.PR  = TR^(1/n);
            pt_2    = station_in.total.p * obj.PR;
            
            
            %% Calculate post-stator velocities
            V_3     = obj.V;                        % [m/s] Stator/stage outflow axial velocity
            c_w_3   = V_3 * tan(obj.alpha_out_s);   % [m/s] Stator/stage outflow whirl velocity component
            V_abs_3 = sqrt(V_3^2 + c_w_3^2);        % [m/s] Stator/stage outflow absolute velocity

            
            %% Assume constant total properties over stator
            total_3.T = Tt_2;
            total_3.p = pt_2;
            
            %% Update outflow and bleed flow stations
            if ~isempty(station_out)
                %% Update outflow station object
                updateStation(station_out, ['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, station_in.mdot, V_3);
                
            else
                %% Create outflow station object
                station_out = Station(['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, station_in.mdot);
                updateV(station_out, V_3);
                obj.flow_object.stations = [obj.flow_object.stations, station_out];
            end
            updateMassFrac(station_out, station_in.MassFrac);
            updateCw(station_out, c_w_3);
            if ~isempty(station_bleed)
                obj.mdot_bleed  = station_bleed.mdot;
            else
                obj.mdot_bleed  = 0;
                %% Add new bleed station
                station_bleed = Station(['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, 0);
                flow_object_bleed.stations = [flow_object_bleed.stations, station_bleed];
            end
            updatemdot(station_out, (station_in.mdot - obj.mdot_bleed));
            %% Update bleed outflow station
            updateStation(station_bleed, ['Conditions post-' obj.name], obj.station_out_ident, station_in.static, total_3, obj.mdot_bleed, V_3); 
            updateMassFrac(station_bleed, station_in.MassFrac);
            setBleedDir(station_bleed, 1);
            
            %% Update r_m_3
            updatermean(station_out, r_m_3);
            
            
            %% Calculate stator solidity according to Lieblein's criterion
            DF_s    = 0.45;     % Assume Diffusion Factor of 0.45
            obj.solidity_s  = abs(cos(obj.alpha_in_s) * (tan(obj.alpha_in_s) - tan(obj.alpha_out_s))/(2 * (DF_s - 1 + cos(obj.alpha_in_s)/cos(obj.alpha_out_s))));    % [-] Lieblein's criterion (Source: Turbomachinery slides L8S14)

            
            %% Determine stator properties and do blade estimation
            r_mean_stat         = 0.5* (r_m_2 + r_m_3);
            tc_rats_stat        = [0.1, 0.03];
            Re_min              = 300000;       % [-] Minimum Reynolds number over a blade (Farokhi2014, pg 6.22)
            Re_typ              = 500000;       % [-] Typical Reynolds number over a blade (Farokhi2014, pg 628)
            lambda_sutherland   = 1.512041288 * 10^(-6);
            C                   = 120; % Sutherland's constant (air)
            ap                  = getGasProp(T_2, station_in.MassFrac);
                cp              = ap(1);
                gamma           = ap(2);
                R               = ap(3);
                clear ap;
            p_2                 = pt_2 * (T_2/Tt_2)^(gamma/(gamma-1));
            mu_s                = lambda_sutherland * T_2^(3/2)/(T_2 + C); % Sutherland's equation
            nu_s                = mu_s/(p_2/(R*T_2));     % [m^2/s] Kinematic viscosity of stator inflow at cruise altitude
            M_rel_2             = V_rel_2/sqrt(gamma * R * T_2);
            obj.alpha_in_s      = obj.alpha_out_r;
            rho_stat_in         = p_2/(R * T_2);
            A_stat_in           = station_in.mdot/(rho_stat_in * station_in.V);
            h_stat_in           = A_stat_in/(2 * pi() * station_in.r_mean);
            h_stat_out          = station_out.r_tip - station_out.r_hub;
            h_mean_stat         = 0.5*(h_stat_in+h_stat_out);
            obj.statorblade     = aerocalc_comp_Farokhi(obj.statorblade, h_mean_stat, r_mean_stat, tc_rats_stat, obj.solidity_s, Re_typ, nu_s, M_rel_2, V_rel_2, obj.alpha_in_s, obj.alpha_out_s);
            
            %% Update stage length
            obj.length  = obj.statorblade.length + obj.rotorblade.length;
            if ~isempty(obj.igv)
                obj.length  = obj.length + obj.igv.length;
            end
            if ~isempty(obj.duct_in)
                obj.length  = obj.length + obj.duct_in.length;
            end
            updatexloc(station_out, station_in.x_loc + obj.length);
            
            %% Update maximum total pressure (req'd for pressure thickness calculation)
            obj.p_max   = max([station_in.total.p, station_out.total.p]);
        end
        
        function obj = RPMset(obj, RPM)
            obj.RPM = RPM;
        end
        
        function obj = outVaxset(obj, V_ax)
            obj.V = V_ax; % [m/s] outflow axial velocity
        end
        
        function obj = alphaOutset(obj, alpha_out)
            obj.alpha_out = alpha_out;
        end
        
        function obj = degreeOfReactionset(obj, Lambda)
            if ~isempty(Lambda)
                if Lambda>=0.1 && Lambda<=0.9
                    obj.Lambda  = Lambda;
                else
                    obj.Lambda   = [];
                end
            else
                obj.Lambda = [];
            end
        end
        
        function obj = lambdaset(obj, lambda)
            if ~isempty(lambda)
                obj.lambda = lambda;
            end
        end
        
        function obj = stationset(obj, station_in_new, station_out_new)
            if ~isempty(station_in_new) && isa(station_in_new, 'int')
                obj.station_in_ident = station_in_new;
            end
            if ~isempty(station_out_new) && isa(station_out_new, 'int')
                obj.station_out_ident = station_out_new;
            end
        end
        
        function obj = rmoutset(obj, r_m_out)
            obj.r_m_out_req     = r_m_out;
        end

        function obj = shaftDiaset(obj, D_shaft)
            if isempty(D_shaft) || D_shaft <=0
                obj.D_shaft = [];
            else
                obj.D_shaft = D_shaft;
            end
        end
        
        
        
        
        
        
        
        
        
        
    end
        

end
classdef InletGuideVane < Aerocomponent
    properties (SetAccess = private)
        solidity;           % [-] Solidity of IGV stator row
        Nblades;            % [-] Number of IGV stator blades
        V;                  % [m/s] Axial outflow velocity
        station_in_ident;   % [-] inflow station identifier (number)
        station_out_ident;  % [-] Outflow station identifier (number)
        alpha_in;           % [rad] Actual inflow angle
        alpha_out;          % [rad] Desired outflow angle
        blade;              % Container for blade object
        p_max;              % [Pa] Maximum total pressure within component
        r_m_out_req = [];   % [m] Required mean outflow radius
        r_max;              % [m] Maximum occurring radius in the component
%         matdensity;         % [kg/m^3] Material density
    end
    
    methods
        function obj = InletGuideVane(name, flow_nr, station_in_ident, station_out_ident, alpha_out, V_out, material)
            obj@Aerocomponent(name, flow_nr);               % Set IGV name and flow number through the Aerocomponent constructor
            obj.station_in_ident    = station_in_ident;     % [-] IGV inlet station number
            obj.station_out_ident   = station_out_ident;    % [-] IGV outflow station number
            if nargin>=5
                obj.alpha_out       = alpha_out;            % [rad] IGV desired outflow angle
                if nargin>=6
                    obj.V           = V_out;                % [m/s] IGV desired axial outflow velocity
                    if nargin>=7
                        obj.material= material;
                    else
                        obj.material= 'steel';
                    end
                else
                    obj.V           = [];
                    obj.material    = 'steel';
                end
            else
                obj.alpha_out       = [];                    % [rad] IGV desired outflow angle placeholder
                obj.V               = [];
                obj.material        = 'steel';
            end
        end
        
        function aerocalc(obj, flow_obj, alpha_out, V)
            %% Find in- and outflow stations
            station_in  = [];
            station_out = [];
            for i=1:length(flow_obj.stations)
                if flow_obj.stations(i).number == obj.station_in_ident
                    station_in  = flow_obj.stations(i);
                elseif flow_obj.stations(i).number == obj.station_out_ident
                    station_out = flow_obj.stations(i);
                end
            end
            
            %% Process possible lower input numbers
            if nargin==4
                obj.alpha_out   = alpha_out;
                obj.V           = V;
            elseif nargin == 3
                obj.alpha_out   = alpha_out;
                obj.V           = station_in.V;
            else
                obj.alpha_out   = 0;
                obj.V           = station_in.V;
            end
            
            if isempty(obj.V)
                obj.V   = station_in.V;
            end
            
            %% Calculate outflow corresponding whirl velocity
            c_w_out     = tan(obj.alpha_out) * obj.V;
            
            %% Create/update outflow station
            if ~isempty(station_out)
                updateStation(station_out, ['Conditions post-' obj.name], obj.station_out_ident, station_in.static, station_in.total, station_in.mdot, obj.V);
            else
                station_out = Station(['Conditions post-' obj.name], obj.station_out_ident, station_in.static, station_in.total, station_in.mdot);
                updateV(station_out, obj.V);
                flow_obj.stations = [flow_obj.stations, station_out];
            end
            updateCw(station_out, c_w_out);
            updateMassFrac(station_out, station_in.MassFrac);
            if isempty(obj.r_m_out_req)
                updatermean(station_out, station_in.r_mean);
            else
                updatermean(station_out, obj.r_m_out_req);
            end
            
            %% Determine blade characteristics
            obj.solidity        = 1;                                        % [-] Assume blade solitidy
            tc_rats             = [0.1, 0.03];                              % [-] Default t/c ratios for hub and tip
            Re_min              = 300000;                                   % [-] Minimum Reynolds number over a blade (Farokhi2014, pg 6.22)
            lambda_sutherland   = 1.512041288 * 10^(-6);                    % 
            C                   = 120;                                      % Sutherland's constant (air)
            mu_in               = lambda_sutherland * station_in.static.T^(3/2)/(station_in.static.T + C); % Sutherland's formula
            nu_in               = mu_in/station_in.rho;                     % [m^2/s] Kinematic viscosity at cruise altitude
            obj.alpha_in        = atan2(station_in.c_w, station_in.V);      % [rad] Inflow angle
            V_rel               = sqrt(station_in.c_w^2 + station_in.V^2);  % [m/s] Inflow velocity
            M_rel               = V_rel / station_in.a;                     % [-] Inflow Mach number
            obj.p_max           = station_out.total.p;                      % [Pa] Maximum total pressure
            
            %% Create blade
            if isempty(obj.blade)
                obj.blade = Blade([obj.name ' IGV blade'], station_in.r_hub + station_out.r_hub, station_in.r_tip + station_out.r_tip, 4, 0.12, obj.material);
            end  
            aerocalc_comp_Farokhi(obj.blade, 0.5*(station_in.r_tip + station_out.r_tip - station_in.r_hub + station_out.r_hub), 0.5*(station_in.r_mean + station_out.r_mean), tc_rats, obj.solidity, Re_min, nu_in, M_rel, V_rel, obj.alpha_in, obj.alpha_out);
            
            %% Determine number of blades
            obj.Nblades = ceil(2*pi()*station_in.r_mean*obj.solidity/obj.blade.chord);
            
            %% Determine stage length
            obj.length  = obj.blade.length;     % [m] Assume stage length equal to blade length
            
            %% Update outflow station location
            updatexloc(station_out, station_in.x_loc + obj.length);
            
            obj.r_max   = max(station_in.r_tip, station_out.r_tip);
        end
        
        function mymass = getmass(obj)
            %% Find blade mass
            getmass(obj.blade);
            
            %% Find casing mass
            t_min   = 0.001;    % [m] Guesstimated minimum material thickness
            if isempty(obj.sigma_yield)
                getdensity(obj);
            end
            t_pres_comp = obj.p_max * obj.r_max / obj.sigma_yield;
            if t_pres_comp < t_min
                t_pres = t_min;
            else
                t_pres = t_pres_comp;
            end
            m_case  = 2 * pi() * obj.r_max * t_pres  * obj.length * obj.density;

            
            %% Sum all mass contributions
            obj.mass    = obj.Nblades * obj.blade.mass + m_case;
            mymass      = obj.mass;
        end
        
        function obj = rmoutset(obj, r_m_out)
            obj.r_m_out_req = r_m_out;
        end
        
        function obj = stationset(obj, station_in_nr, station_out_nr)
            if ~isempty(station_in_nr)
                obj.station_in_ident    = station_in_nr;
            end
            if ~isempty(station_out_nr)
                obj.station_out_ident    = station_out_nr;
            end
        end
    end
    
end
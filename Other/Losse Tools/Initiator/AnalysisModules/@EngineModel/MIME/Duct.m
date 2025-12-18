classdef Duct < Aerocomponent
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-11-21
    % halbemulder@gmail.com
    %-----------------------
    properties
        station_in;
        station_out;
        pres_rat;               % [-] Pure total pressure loss ratio over component (N.B. pressure loss due to this term does not correspond to total temperature loss!)
        area;
        diameter_inner;
        p_max;
        T_max;
        r_m_out_req=[];         % [m] Required outflow mean radius
        max_angle=deg2rad(45);  % [rad] Maximum allowable angle of mean line slope
        diameters=[];           % [m] Structure containing values for in- and outflow inner and outer diameters
        V_out_req=[];           % [m/s] Required axial outflow velocity
    end
    
    methods
        function obj = Duct(name, Flow, station_in, station_out, pres_rat)
            obj@Aerocomponent(name, Flow);
            obj.station_in  = station_in;
            obj.station_out = station_out;
            obj.pres_rat    = pres_rat;
            
            obj.length      = 0.5;  % Default length to 0.5[m]
        end
        
        
        function [obj] = aerocalc(obj, flow_object)
            %% Load stations
            %isfound_in = false;
            isfound_out = false;
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in;
                    station_in_obj = flow_object.stations(i);
                    %isfound_in = true;
                elseif flow_object.stations(i).number == obj.station_out;
                    station_out_obj = flow_object.stations(i);
                    station_out_number = i;
                    isfound_out = true;
                end
            end
            
            if isfound_out == false
                station_out_obj = copy(station_in_obj);
%                 station_out_obj.name = ['Post-' obj.name ' conditions'];
%                 station_out_obj.number = obj.station_out;
                updateName(station_out_obj, ['Post-' obj.name ' conditions']);
                updateNumber(station_out_obj, obj.station_out);
            end
            
            %% Set outflow radius
            if ~isempty(obj.r_m_out_req)
                updatermean(station_out_obj, obj.r_m_out_req);
            else
                updatermean(station_out_obj, station_in_obj.r_mean);
            end
            
            %% Set outflow axial velocity
            if ~isempty(obj.V_out_req)
                updateV(station_out_obj, obj.V_out_req);
            else
                updateV(station_out_obj, station_in_obj.V);
            end
            
            %% Take into account possible pressure ratio
            total   = station_in_obj.total;
            total.p = station_in_obj.total.p * obj.pres_rat;
            % Assuming no change in temperature
            updateTotal(station_out_obj, total);

            %% Check for negative hub radii
            while station_out_obj.r_hub < 0
                %% Calculate mean radius for achieving HT-ratio of 0.1
                HT_des      = 0.1;
                r_tip_new   = sqrt(station_out_obj.area / (pi() * (1 - HT_des^2)));
                r_hub_new   = HT_des * r_tip_new;
                r_m_new     = mean([r_tip_new, r_hub_new]);
                %% Update outflow r_mean
                updatermean(station_out_obj, r_m_new);
            end
            
            %% Calculate duct length
            if station_out_obj.r_mean ~= station_in_obj.r_mean
                obj.length  = abs((station_in_obj.r_mean - station_out_obj.r_mean)/tan(obj.max_angle));
            elseif station_out_obj.V ~= station_in_obj.V
                obj.length  = abs((station_in_obj.r_tip - station_out_obj.r_tip)/tan(obj.max_angle));
            else
                obj.length  = 0;
            end
            
            if isempty(obj.length)
                obj.length = 0;
            end
%             station_out_obj.x_loc   = station_in_obj.x_loc + obj.length;
            updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
            
            if isfound_out == true
                flow_object.stations(station_out_number) = station_out_obj;
            else
                flow_object.stations = [flow_object.stations, station_out_obj];
            end
            
            %% Calculate duct properties
            obj.area = station_out_obj.mdot/(station_out_obj.rho * station_out_obj.V);
            obj.p_max = station_in_obj.total.p;
            obj.T_max = station_in_obj.total.T;
            
            %% Calculate diameters
%             dr = station_out_obj.area/(2 * pi() * station_out_obj.r_mean);
%             obj.diameter_inner = 2 * (station_out_obj.r_mean - 0.5 * dr);
%             obj.diameter = 2 * (station_out_obj.r_mean + 0.5 * dr);
            obj.diameters.inflow_inner  = station_in_obj.r_hub;
            obj.diameters.inflow_outer  = station_in_obj.r_tip;
            obj.diameters.outflow_inner = station_out_obj.r_hub;
            obj.diameters.outflow_outer = station_out_obj.r_tip;
            obj.diameter_inner  = 2 * min([station_out_obj.r_hub, station_in_obj.r_hub]);   % [m] Minimum inner diameter
            obj.diameter        = 2 * max([station_out_obj.r_tip, station_in_obj.r_tip]);   % [m] Maximum outer diameter
        end
        
        function mymass = getmass(obj)
            %% Get material properties
            if obj.T_max > convtemp(700,'F','K')
                obj.material = 'steel';
            else
                obj.material = 'titanium';
            end
            getdensity(obj);
            
            %% Calculate wall thickness
            t = obj.p_max * obj.diameter/(2 * obj.sigma_yield);
            
            %% Calculate volume
            if ~isempty(obj.diameters)
                vol_out = mean([obj.diameters.inflow_outer, obj.diameters.outflow_outer]) * pi() * t * obj.length;
                vol_in  = mean([obj.diameters.inflow_inner, obj.diameters.outflow_inner]) * pi() * t * obj.length;
            else
                vol_out = obj.diameter * pi() * t * obj.length;
                vol_in  = obj.diameter_inner * pi() * t * obj.length;
            end
            vol     = vol_out + vol_in;
            
            %% Calculate mass
            obj.mass = vol * obj.density;
            mymass = obj.mass;
        end
        
        function obj = setrmout(obj, rm_out)
            obj.r_m_out_req     = rm_out;
        end
        
        function obj = setVout(obj, V_out)
            obj.V_out_req       = V_out;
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
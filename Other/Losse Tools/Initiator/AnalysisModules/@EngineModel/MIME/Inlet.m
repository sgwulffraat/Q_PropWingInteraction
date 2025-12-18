classdef Inlet < Aerocomponent
    %% Inlet modelling component
    %% N.B. Needs mass estimation routine!
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-03-01
    % halbemulder@gmail.com
    %-----------------------
    % 2017-07-22 - Changed to outflow Mach-controlled
    properties
        efficiency;
        M_ax; % Outflow Mach number (axial)
        V_ax; % axial velocity after Inlet
        station_in;     % Inflow station number
        station_out;    % Outflow station number
        HT_ratio=0.2;       % [-] Outflow hub-to-tip ratio
        HT_in = 0;      % [-] Inflow hub-to-tip radius
    end
    
    methods
        function obj = Inlet(name, Flow, efficiency, diameter, M_ax, station_in, station_out)
            obj@Aerocomponent(name, Flow);
            obj.efficiency  = efficiency;
            obj.diameter    = diameter;
            obj.M_ax        = M_ax;
            obj.station_in  = station_in;
            obj.station_out = station_out;
        end
        
        
        function [obj] = aerocalc(obj, flow_object)
            %% Find inflow and outflow stations
            isfound_in  = false;
            isfound_out = false;
            
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in
                    station_in_obj = flow_object.stations(i);
                    station_in_ident = i;
                    isfound_in = true;
                elseif flow_object.stations(i).number == obj.station_out
                    station_out_obj = flow_object.stations(i);
                    station_out_ident = i;
                    isfound_out = true;
                end
            end
            
            

            rho_total   = station_in_obj.rho_total;
            rho         = station_in_obj.rho;
            total.T     = station_in_obj.total.T;
            static.T    = total.T/(1 + ((station_in_obj.gamma - 1)/2) * obj.M_ax^2);
            obj.V_ax    = obj.M_ax * sqrt(station_in_obj.gamma * station_in_obj.R * static.T);
            total.p     = station_in_obj.static.p*(1+(obj.efficiency*station_in_obj.V^2/2/station_in_obj.cp/station_in_obj.static.T))^(station_in_obj.gamma/(station_in_obj.gamma-1));
            static.p    = total.p * (total.T/static.T)^(-station_in_obj.gamma/(station_in_obj.gamma-1));
            ap          = getAirProp(total.T);      % Retreive Inlet air properties
                cp2         = ap(1);                % C_p air at the Inlet
                ka2         = ap(2);                % Kappa_air at the Inlet
            
            %% create output object
            Station_out         = Station(['Post-' obj.name ' conditions'], obj.station_out, static, total, 0);
            updateV(Station_out, obj.V_ax);
            
            area_out        = pi() * ((obj.diameter/2)^2 - (obj.HT_ratio*obj.diameter/2)^2);
            r_mean_out      = obj.diameter*(1+obj.HT_ratio)/4;
            mdot            = Station_out.rho * area_out * obj.V_ax;
            updatemdot(station_in_obj, mdot);
            updatemdot(Station_out, mdot);
            updatermean(Station_out, r_mean_out);
            

            totaltostatic(Station_out);
            if isempty(obj.length)
                obj.length = 0.5; % Assume inlet length = 50cm if not given
            end
            updatexloc(Station_out, 0 + obj.length);
            

            %% Update inflow r_mean to provide set HT-ratio
            r_mean_in = sqrt(station_in_obj.area/pi())/(2*sqrt(1 -obj.HT_in^2))*(obj.HT_in+1);
            updatermean(station_in_obj, r_mean_in);
            
            if isfound_out == false
                flow_object.stations = [flow_object.stations, Station_out];
            else
                flow_object.stations(station_out_ident) = Station_out;
            end
        end
            
        function mymass = getmass(obj)
            
            %% Placeholder!
            obj.mass = 0;
            
            %% Write away mass estimate
            mymass = obj.mass;
        end
        
        function setHT_in(obj, HT_in)
            obj.HT_in = HT_in;
            
        end
        
        function setHT_out(obj, HT_out)
            obj.HT_ratio = HT_out;
            
        end
        
        function setDia(obj, diameter)
            if diameter >0
                obj.diameter = diameter;
            end
        end
    end
    
end

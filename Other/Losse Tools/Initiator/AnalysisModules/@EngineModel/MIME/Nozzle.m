classdef Nozzle < Aerocomponent
    %% Nozzle object class
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-03-01
    % halbemulder@gmail.com
    %-----------------------
    properties
        station_in;
        station_out;
        efficiency; 
        F;      % Thrust
        F_g;    % Gross Thrust
        diameter_in_inner;
        diameter_out_inner;
        diameter_out_outer;
        area_in;
        area_out;
        p_max;
        T_max;
        choked;
    end
    
    methods
        function obj = Nozzle(name, Flow, station_in, station_out, efficiency)
            obj@Aerocomponent(name, Flow);
            obj.station_in  = station_in;
            obj.station_out = station_out;
            obj.efficiency  = efficiency;
            
            obj.length      = 0.5;      % Length defaults to 0.5[m]
        end
        
        function [obj] = aerocalc(obj, flow_object, flow_object_amb)
            %% Find inflow and outflow stations
            isfound_in  = false;
            isfound_out = false;
            
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in
                    station_in_obj = flow_object.stations(i);
                    isfound_in = true;
                elseif flow_object.stations(i).number == obj.station_out
                    station_out_obj = flow_object.stations(i);
                    isfound_out = true;
                end
            end
            
            isfound_amb = false;
            
            for i=1:length(flow_object_amb.stations)
                if flow_object_amb.stations(i).number == 1
                    station_amb_obj = flow_object_amb.stations(i);
                    isfound_amb = true;
                    break
                end
            end
            
            if isfound_out == false
                station_out_obj = copy(station_in_obj);
                updateName(station_out_obj, [obj.name ' outflow conditions']);
                updateNumber(station_out_obj, obj.station_out);
            end
            
            
            %% Calculate critical pressure ratio
            pres_rat_crit   = 1/(1-(station_in_obj.gamma-1)/(station_in_obj.gamma+1)/obj.efficiency)^(station_in_obj.gamma/(station_in_obj.gamma-1));
            pres_rat        = station_in_obj.total.p/station_amb_obj.static.p;
                        
            %% Calculate new properties
            if pres_rat > pres_rat_crit
                %% Choked
                obj.choked = true;
                gasprop = getGasProp(station_in_obj.total.T, station_in_obj.MassFrac);
                cp_in = gasprop(1);
                gamma_in = gasprop(2);
                R_in = gasprop(3);
                
                tc = station_in_obj.total.T * (2/(gamma_in + 1)); % Static outflow temperature (critical)
                pc = (1/pres_rat_crit) * station_in_obj.total.p; % Static outflow pressure (critical)
                rho = pc / R_in / tc; % Outflow density
                C = sqrt(gamma_in * R_in * tc); % Axial outflow velocity (== a_local as M=1 due to choked condition)
                
                A = station_in_obj.mdot / rho / C; % Flow area
                gasprop_out = getGasProp(tc, station_in_obj.MassFrac);
                gamma_out = gasprop_out(2); % Outflow gamma
                cp_out = gasprop_out(1);
                R_out = gasprop_out(3);
                
                obj.F = station_in_obj.mdot * (C - station_amb_obj.V) + A * (pc - station_amb_obj.static.p); % Thrust
                obj.F_g = station_in_obj.mdot * (C ) + A * (pc - station_amb_obj.static.p); % Gross thrust
                

                updateV(station_out_obj, C);
                static.p    = pc;
                static.T    = tc;
                updateStatic(station_out_obj, static);
                updateMassFrac(station_out_obj, station_in_obj.MassFrac);
%                 total.p = pc + 0.5 * rho * C^2;
%                 total.T = tc + 0.5 * C^2 / cp_out;
%                 updateTotal(station_out_obj, total);
                
            elseif pres_rat <= 1
                %% If actual pressure ratio over nozzle is lower than 1 (outflow static pressure exceeds inflow total pressure), assume pure duct of 0 length with no losses
                obj.choked = false;
                updateStation(station_out_obj, [obj.name ' outflow conditions'], obj.station_out, station_in_obj.static, station_in_obj.total, station_in_obj.mdot, station_in_obj.V);
                calcprop(station_out_obj);
                
                obj.F = station_in_obj.mdot * (station_out_obj.V - station_amb_obj.V) + station_out_obj.area * (station_out_obj.static.p - station_amb_obj.static.p); % Thrust
                obj.F_g = station_in_obj.mdot * (station_out_obj.V) + station_out_obj.area * (station_out_obj.static.p - station_amb_obj.static.p); % Gross thrust
				obj.length = 0;
                
            else
                %% Unchoked
                obj.choked=false;
                gasprop = getGasProp(station_in_obj.total.T, station_in_obj.MassFrac);
                cp_in = gasprop(1);
                gamma_in = gasprop(2);
                R_in = gasprop(3);
                
                dt = obj.efficiency * station_in_obj.total.T * (1-(1/pres_rat)^((gamma_in - 1)/gamma_in));
                C = sqrt( 2 * cp_in * dt);
                T_out = station_in_obj.total.T - dt;
                gasprop_out = getGasProp(T_out, station_in_obj.MassFrac);
                cp_out = gasprop_out(1);
                gamma_out = gasprop_out(2);
                R_out = gasprop_out(3);
                
                obj.F = station_in_obj.mdot * (C - station_amb_obj.V); % Thrust
                obj.F_g = station_in_obj.mdot * (C ) ; % Gross thrust
				
                updateV(station_out_obj, C);
                static.p    = station_amb_obj.static.p;
                static.T    = T_out;
                updateStatic(station_out_obj, static);
                updateMassFrac(station_out_obj, station_in_obj.MassFrac);
%                 total.p = station_amb_obj.static.p + 0.5 * (station_amb_obj.static.p/(R_out * T_out)) * C^2;
%                 total.T = T_out + 0.5 * C^2 / cp_out;
%                 updateTotal(station_out_obj, total);
            end
            
            %% Write away obtained properties to flow_object
            if isfound_out == true
%                 flow_object.stations(station_out_ident) = station_out_obj;
            else
                flow_object.stations = [flow_object.stations, copy(station_out_obj)];
            end
            
            %% Write geometric properties to object
            obj.area_in = station_in_obj.area;
            obj.area_out = station_out_obj.area;
            obj.p_max = station_in_obj.total.p;
            obj.T_max = station_in_obj.total.T;
            
            %% Calculate diameters
            dr_in = station_in_obj.area/(2 * pi() * station_in_obj.r_mean);
            obj.diameter_in_inner = 2 * (station_in_obj.r_mean - 0.5 * dr_in);
            obj.diameter = 2 * (station_in_obj.r_mean + 0.5 * dr_in);
            % Assume inner diameter stays constant
            obj.diameter_out_inner = obj.diameter_in_inner;
            obj.diameter_out_outer = sqrt(4 * ((obj.diameter_out_inner^2 * pi()/4) + station_out_obj.area) / pi() );
%             station_out_obj.r_mean = 0.25 * (obj.diameter_out_inner + obj.diameter_out_outer);
            updatermean(station_out_obj, 0.25 * (obj.diameter_out_inner + obj.diameter_out_outer));
            
            if isempty(obj.length)
                obj.length = 0;
            end
%             station_out_obj.x_loc   = station_in_obj.x_loc + obj.length;
            updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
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
            t = convlength(0.1,'in','m');
            
            %% Calculate surface area
            if obj.diameter_in_inner ~= 0
                surface_inner = pi() * (obj.diameter_in_inner + obj.diameter_out_inner) * sqrt(obj.length^(2) + (obj.diameter_in_inner - obj.diameter_out_inner)^2);
            else
                surface_inner = 0;
            end
            
            surface_outer = pi() * (obj.diameter + obj.diameter_out_outer) * sqrt(obj.length^(2) + (obj.diameter - obj.diameter_out_outer)^2);
            
            %% Calculate nozzle mass
            obj.mass = (surface_inner + surface_outer) * t * obj.density;
            
            %% Write away
            mymass = obj.mass;
        end
    end
    
end
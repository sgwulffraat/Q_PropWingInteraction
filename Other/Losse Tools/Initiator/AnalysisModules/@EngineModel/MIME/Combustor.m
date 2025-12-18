classdef Combustor < Aerocomponent
    %% Combustor
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-02-28
    % halbemulder@gmail.com
    %-----------------------
    % 2017-06-04 - Solved issue with possibly negative outflow hub radius
    % 2017-03-14 - Included carry-over of r_mean (constant mean radius)
    % 2017-02-28 - Documented version (?)
    properties
        time_residence; % Residence time
        V;              % Outflow velocity
        %T_in;           % Combustor Inlet temperature
        T_out;          % Combustor outlet temperature
        D_inner;        % Inner diameter
        D_outer;        % Outer diameter
        D_liner_inner;  % Inner liner diameter
        D_liner_outer;  % Outer liner diameter
        t_outer;        % Outer case thickness
        t_inner;        % Inner case thickness
        t_liner = convlength(0.055, 'in', 'm'); % Liner thickness (source: WATE)
        liner_distance=0.2;     % liner distance as burner height percentage 
        %sigma_yield=250000000;  % Material yield strength currently steel, needs better source (currently lower value from wiki)
        PR;             % Combustor pressure ratio
        P;              % Combustor pressure
        mdotf;          % Fuel mass Flow
        t_fuel=288.15;  % fuel temperature, defaults to 288.15
        fueltype;       % Type of fuel (1=Kerosene, 2=Hydrogen(H2), 3=Methane(CH4))
        fueltype_name;
        station_in;     % inflow Station identifier
        station_out;    % outflow Station identifier
        efficiency=1;   % Combustor efficiency (defaults to 1)
        power;          % Power generated in the combustion chamber
%         dim_par='const_Vax';   % String selecting which criterion is used for combustor sizng; options 'const_A' (constant flow area), 'const_Vax' (constant axial velocity), 'set_Vax' (given axial outflow velocity), 'M05' (outflow Mach number of 0.5) or 'M1' (unity outflow Mach number)
        dim_par='M05';   % String selecting which criterion is used for combustor sizng; options 'const_A' (constant flow area), 'const_Vax' (constant axial velocity), 'set_Vax' (given axial outflow velocity), 'M05' (outflow Mach number of 0.5) or 'M1' (unity outflow Mach number)
    end
    
    methods
        function obj = Combustor(name, Flow, T_out, time_residence, fueltype, station_in, station_out, PR, efficiency)
            obj@Aerocomponent(name, Flow);
            obj.T_out       = T_out;
            obj.time_residence = time_residence;
            obj.fueltype    = fueltype;
            obj.station_in  = station_in;
            obj.station_out = station_out;
            obj.PR          = PR;
            obj.efficiency  = efficiency;
            
            obj.material = 'steel'; % assume steel as Combustor material (WATE)
            
            
            obj=getdensity(obj);
            switch obj.fueltype
                case 1
                    obj.fueltype_name = 'kerosene';
                case 2
                    obj.fueltype_name = 'hydrogen';
                case 3
                    obj.fueltype_name = 'methane';
            end

            
        end
        
        function mymass = getmass(obj)            
            %% Compute required wall thicknesses
            obj.t_outer = obj.P * obj.D_outer /(2 * obj.sigma_yield); % sigma_yield is assumed as maximum allowable stress. N.B. No temperature effects on yield strength taken into account yet!
            obj.t_inner = obj.t_outer;
            
            %% Compute component mass contributions
            W_liner_i = pi() * obj.length * obj.D_liner_inner * obj.t_liner * obj.density;
            W_liner_o = pi() * obj.length * obj.D_liner_outer * obj.t_liner * obj.density;
            W_dome = convmass((0.0106*convlength(obj.length,'m','ft') *((convlength(obj.D_outer,'m','ft')/2)^2 - (convlength(obj.D_inner,'m','ft')/2)^2) ), 'lbm','kg'); % N.B. OnatKlees cite this equation without the length term!
            W_case_i = pi() * obj.length * obj.D_inner * obj.t_inner * obj.density;
            W_case_o = pi() * obj.length * obj.D_outer * obj.t_outer * obj.density;
            obj.mass = W_liner_i + W_liner_o + W_dome + W_case_i + W_case_o;
            
            mymass=obj.mass;
            
        end
        
        function [obj] = aerocalc(obj, flow_object)
            %% Set Fuel Properties (taken from "combustion.m")
            if obj.fueltype == 1 % Kerosene                         
                Qf              =	42.8E6;         % Specific energy Kerosene [J/kg] ?
                Hv              =   38.75E3;        % Vaporization enthalpy? [J/kg]
                cpf             =   2039.85;        % Specific heat capacity
                cpd             =   cpf;
                molWFuel        =   167.31125/1000; % kg/mol (N.B. Differs highly from value quoted in Tang2010 (142.2817g/mol)?)
                tref            =   298.15; %reference Temperature Kerosne [K] ?
            elseif obj.fueltype == 2 % H2                 
                Qf              =   120*1e6;        % Lower Heating Value Kerosene [J/kg] ?             
                propH2          =   H2Prop(tf); 
                molWFuel        =   2.01588/1000;   
                tref            =   298.15;
                cpf             =   propH2(2);
                cpd             =   14304.59;
                Hv              =   0;
            elseif obj.fueltype == 3 % Methane 
                % Qp = Hp - Hr = (Hm,H2O+Hm,CO2) - (Hm,CH4+Hm,O2)              
                Qf              =   50E6;           % Lower Heating Value Kerosene [J/kg] ?
                Hv              =   0;
                cpf             =   methane(tf);          
                molWFuel        =   16.0425/1000; 
                tref            =   298.15;
                cpd             =   2224.75;

            end
            
            %% Find inflow Station
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in
                    station_in_obj = flow_object.stations(i);
                end
                    
            end
            %% Set inflow pressure as pressure within the combustor
            obj.P = station_in_obj.total.p;
            
            
            %% Obtain Combustor exit conditions (according to "combustion.m")
            % Set incoming gas properties
            MassFrac1 = station_in_obj.MassFrac;
            
            n=1;
            while n == 1
                % Find gas properties at outflow temperature
                gp2     = getGasProp(obj.T_out, MassFrac1);
                cp2     = gp2(1);
                gamma2  = gp2(2);
                R2      = gp2(3);
                
                % Find temperature difference
                dt      = obj.T_out - station_in_obj.total.T;
                deltaQ  = cpf * obj.t_fuel - cpd * tref;
                mdotf   = station_in_obj.mdot * cp2 * dt/(Qf + deltaQ - Hv/molWFuel)/obj.efficiency;
                
                % Obtain new gas composition
                gascomp     = GasComposition(station_in_obj.MassFrac, station_in_obj.mdot, mdotf, obj.fueltype);
                MassFrac2   = gascomp(1:5);
                %mCO2        = gascomp(6);
                %mH2O        = gascomp(7);
                
                
                %% Define stopping criterion
                m   = abs(MassFrac2-MassFrac1)./MassFrac2;
                if max(m) < 1e-3
                    n=0;
                else
                    MassFrac1 = MassFrac2;
                end
                
            end
            
            %% Check for low fuel consumption
            if mdotf < 1e-8
                mdotf=0;
            end
            
            %% Set found fuel Flow to object property
            obj.mdotf = mdotf; 
            
            %% Find outflow Station
            isfound = false;
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_out
                    station_out_obj = flow_object.stations(i);
                    isfound = true;
                end
            end
            if isfound==false
                station_out_obj = copy(station_in_obj);
            end
            
            %% Calculate outflow station parameters
            switch obj.dim_par
                case 'const_Vax'
                    %% Assuming axial velocity remains constant over the component
                    obj.V       = station_in_obj.V;
                    obj.length  = obj.V * obj.time_residence;

                    %% Overwrite with new values
                    total.T     = obj.T_out;
                    total.p     = obj.PR * station_in_obj.total.p;
                    updateStation(station_out_obj, 'Post-Combustor conditions', obj.station_out, [], total, (station_in_obj.mdot + obj.mdotf), station_in_obj.V);
                    updateMassFrac(station_out_obj, MassFrac2);
                    updatermean(station_out_obj, station_in_obj.r_mean);
                    updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
                    station_out_obj             = totaltostatic(station_out_obj);

                    %% Check for negative inner radius
                    if station_out_obj.r_hub <= 0
                        %% Calculate new mean radius for constant hub radius
                        r_tip_new   = sqrt((pi() * station_in_obj.r_hub^2 + station_out_obj.area) / pi());
                        r_mean_new  = (station_in_obj.r_hub + r_tip_new)/2;
                        updatermean(station_out_obj, r_mean_new);
                    end
                    
                case 'set_Vax'
                    %% Check for valid outflow velocity present, otherwise set to inflow velocity value
                    if isempty(obj.V) || obj.V <1
                        obj.V   = station_in_obj.V;
                    end
                    
                    %% Assuming axial velocity averages over the component
                    obj.length  = mean([station_in_obj.V, obj.V]) * obj.time_residence;

                    %% Overwrite with new values
                    total.T     = obj.T_out;
                    total.p     = obj.PR * station_in_obj.total.p;
                    updateStation(station_out_obj, 'Post-Combustor conditions', obj.station_out, [], total, (station_in_obj.mdot + obj.mdotf), obj.V);
                    updateMassFrac(station_out_obj, MassFrac2);
                    updatermean(station_out_obj, station_in_obj.r_mean);
                    updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
                    station_out_obj             = totaltostatic(station_out_obj);

                    %% Check for negative inner radius
                    if station_out_obj.r_hub <= 0
                        %% Calculate new mean radius for constant hub radius
                        r_tip_new   = sqrt((pi() * station_in_obj.r_hub^2 + station_out_obj.area) / pi());
                        r_mean_new  = (station_in_obj.r_hub + r_tip_new)/2;
                        updatermean(station_out_obj, r_mean_new);
                    end
                    
                case 'const_A'
                    %% Assuming flow area remains constant over the combustor
                    %% Solve for outflow axial velocity (assume purely axial outflow)
                    fun     = @(V_ax) (obj.PR * station_in_obj.total.p/R2)*V_ax * station_in_obj.area/((1 + (gamma2 - 1)/(gamma2 * 2 * R2) * (V_ax^2/obj.T_out - 2*cp2))^(gamma2/(gamma2-1)) * (obj.T_out - V_ax^2/(2*cp2))) - (station_in_obj.mdot + obj.mdotf);
                    try
                        V_ax_out= fzero(fun, [station_in_obj.V, 10*station_in_obj.V]);
                    catch conv_errors
                    end
                    if ~isempty(conv_errors)
                        V_ax_out= fzero(fun, [station_in_obj.V, 100*station_in_obj.V]);
                    end
                    
                    %% Guesstimate combustor length
                    obj.length  = mean([station_in_obj.V, V_ax_out]) * obj.time_residence;

                    %% Overwrite with new values
                    total.T     = obj.T_out;
                    total.p     = obj.PR * station_in_obj.total.p;
                    updateStation(station_out_obj, 'Post-Combustor conditions', obj.station_out, [], total, (station_in_obj.mdot + obj.mdotf), V_ax_out);
                    updateMassFrac(station_out_obj, MassFrac2);
                    updatermean(station_out_obj, station_in_obj.r_mean);
                    updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
                    station_out_obj             = totaltostatic(station_out_obj);
                    
                case {'M1', 'M05'}
                    switch obj.dim_par
                        case 'M1'
                            %% Assumes outflow Mach number is equal to 1
                            M_out   = 1;
                        case 'M05'
                            %% Assumes outflow Mach number is equal to 0.5
                            M_out   = 0.5;
                    end
                    %% Calculate static temperature
                    total.T = obj.T_out;
                    Ts_out  = total.T /(1 + (gamma2-1)/2 * M_out^2);
                    
                    %% Calculate static pressure
                    total.p = obj.PR * station_in_obj.total.p;
                    ps_out  = total.p /((1 + (gamma2-1)/2 * M_out^2)^(gamma2/(gamma2-1)));
                    
                    %% Set outflow velocity
                    obj.V   = M_out * sqrt( gamma2 * R2 * Ts_out);
                    
                    
                    %% Calculate combustor length
                    obj.length  = mean([station_in_obj.V, obj.V]) * obj.time_residence;

                    %% Overwrite with new values
                    updateStation(station_out_obj, 'Post-Combustor conditions', obj.station_out, [], total, (station_in_obj.mdot + obj.mdotf), obj.V);
                    updateMassFrac(station_out_obj, MassFrac2);
                    updatermean(station_out_obj, station_in_obj.r_mean);
                    updatexloc(station_out_obj, station_in_obj.x_loc + obj.length);
                    station_out_obj             = totaltostatic(station_out_obj);

                    %% Check for negative inner radius
                    if station_out_obj.r_hub <= 0
                        %% Calculate new mean radius for constant hub radius
                        r_tip_new   = sqrt((pi() * station_in_obj.r_hub^2 + station_out_obj.area) / pi());
                        r_mean_new  = (station_in_obj.r_hub + r_tip_new)/2;
                        updatermean(station_out_obj, r_mean_new);
                    end
            end
            
            %% Write station to flow object stations array if not yet present
            if isfound==true
%                 flow_object.stations(station_out_number) = station_out_obj;
            else
                flow_object.stations = [flow_object.stations, station_out_obj];
            end
            
            %% Compute combustion chamber power
            obj.power   = obj.efficiency * station_out_obj.cp * obj.mdotf * (station_out_obj.total.T - station_in_obj.total.T);
            
            
            %% Compute diameters
            dr_out = station_out_obj.area/(2 * pi() * station_out_obj.r_mean);
            obj.D_inner = 2 * (station_out_obj.r_mean - dr_out);
            obj.D_outer = 2 * (station_out_obj.r_mean + dr_out);
            obj.diameter = obj.D_outer;
            
            obj.D_liner_inner = obj.D_inner + obj.liner_distance*(obj.D_outer - obj.D_inner);
            obj.D_liner_outer = obj.D_outer - obj.liner_distance*(obj.D_outer - obj.D_inner);
            
            
        end
        
        function obj = setVax(obj, V_ax)
            if V_ax > 0
                obj.V   = V_ax;
            end
        end
    end
    
end
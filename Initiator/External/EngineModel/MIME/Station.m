classdef Station < handle & matlab.mixin.Copyable
	properties (SetAccess = private)
		name;       % Station name
		number;     % Station number, 1 = ambient
		static;     % Structure of static properties
		total;      % Structure of total properties
		area;       % Local Flow area (m^2)
		rho;        % Local Flow density (based on static properties)
        rho_total;  % Local Flow density (based on total properties)
		V;          % Local (axial) Flow velocity
		mdot;       % Local mass Flow rate (kg/s)
        mdot_std;   % [kg/s] Standardized mass flow rate
        cp;
        gamma;
        R=287.058;  % specific gas constant N.B. currently set for default to dry air value
        MassFrac=[0.7547 0.2320 0.0128 0.00046 0];    % default to air Mass Fraction
        bleed_dir;  % Bleed air direction (1=supply, -1=demand)
        r_mean;     % [m] Local mean radius
        r_hub;      % [m] Local hub radius
        r_tip;      % [m] Local tip radius
        x_loc;      % [m] Distance in x (axial) direction from inlet face
        c_w=0;      % [m/s] Flow whirl velocity, defaults to 0
        M;          % [-] Local Mach number
        a;          % [m/s] Local speed of sound
        offDesign;  % Array containing offDesign structures
	end
	methods

		function obj = Station(name, number, static, total, mdot)
			obj.name=name;
			obj.number=number;
			obj.static=static;
			obj.total=total;
            obj.mdot = mdot;
		end

        
		function obj = totaltostatic(obj)
%             rho_old = 0;
%             while isempty(obj.rho) || ((abs(rho_old-obj.rho)/obj.rho)>=0.01)
%                 if isempty(obj.rho)
%                     obj.rho = 1;
%                     rho_old = 0;
%                 else
%                     rho_old = obj.rho;
%                 end
%                 calcprop(obj);
%                 if isempty(obj.V)
%                     obj.V = 0;
%                 end
%                 if isempty(obj.c_w)
%                     obj.c_w = 0;
%                 end
%                 V_abs = sqrt(obj.V^2 + obj.c_w^2);
%             	%obj.static.p = obj.total.p - 0.5 * obj.rho * V_abs^(2);
%                 obj.static.p = obj.total.p * (1 + 0.5 * (obj.gamma - 1) * obj.M^2)^(-1);
%                 obj.static.T = obj.total.T - 0.5 * V_abs^(2) / obj.cp;
%                 %obj.static.T = obj.total.T * (1 + 0.5 * (obj.gamma - 1) * obj.M^2)^(-obj.gamma/(obj.gamma - 1));
%                 if obj.static.p < 0
%                     error(['Negative static pressure (' num2str(obj.static.p) 'Pa) found for station ' obj.name ', total pressure =' num2str(obj.total.p) 'Pa, density =' num2str(obj.rho) 'kg/m^3, absolute velocity = ' num2str(V_abs) 'm/s.'])
%                 end
%                 if obj.static.T < 0
%                     error(['Negative static temperature (' num2str(obj.static.T) 'K) found for station ' obj.name ', total temperature =' num2str(obj.total.T) 'K, specific heat for constant pressure c_p =' num2str(obj.cp) 'J/kg/K, absolute velocity = ' num2str(V_abs) 'm/s.'])
%                 end
%             end
            gasprop         = getGasProp(obj.total.T, obj.MassFrac);
            obj.R           = gasprop(3);
            obj.gamma       = gasprop(2);
            obj.cp          = gasprop(1);
            if ~isempty(obj.V)
                V_abs           = sqrt(obj.V^2 + obj.c_w^2);
                obj.static.T    = obj.total.T - (0.5 * V_abs^(2) / obj.cp);
                obj.a           = sqrt(obj.gamma * obj.R * obj.static.T);
                obj.M           = V_abs/sqrt(obj.gamma * obj.R * obj.static.T);
                obj.static.p    = obj.total.p / ((1 + 0.5 * (obj.gamma - 1) * obj.M^2)^(obj.gamma/(obj.gamma-1)));
                obj.rho         = obj.static.p/(obj.R * obj.static.T);
                obj.rho_total   = obj.total.p/(obj.R * obj.total.T);
                obj.area        = obj.mdot/(obj.rho * obj.V);
                %obj.area        = obj.mdot/(obj.rho_total * obj.V);
                calcHubTip(obj);
                
                if obj.static.p < 0
                    error(['Negative static pressure (' num2str(obj.static.p) 'Pa) found for station ' obj.name ', total pressure =' num2str(obj.total.p) 'Pa, density =' num2str(obj.rho) 'kg/m^3, absolute velocity = ' num2str(V_abs) 'm/s.'])
                end
                if obj.static.T < 0
                    error(['Negative static temperature (' num2str(obj.static.T) 'K) found for station ' obj.name ', total temperature =' num2str(obj.total.T) 'K, specific heat for constant pressure c_p =' num2str(obj.cp) 'J/kg/K, absolute velocity = ' num2str(V_abs) 'm/s.'])
                end
                if obj.rho < 0
                    error(['Negative density (rho=' num2str(obj.rho) 'kg/m^3) found for station ' obj.name ', static pressure =' num2str(obj.static.p) 'Pa, static temperature =' num2str(obj.static.T) 'K, gas constant = ' num2str(obj.R) 'J/kg/K.'])
                end
                if ~isempty(obj.mdot) %% Compute standardised massflow rate
%                     [T_std, ~, p_std, ~] = atmosisa(0);
                    T_std = 288.15;
                    R_std = 287.05;
                    p_std = 101325;
                    obj.mdot_std = obj.mdot * sqrt(obj.R*obj.total.T/(R_std * T_std))/(obj.total.p/p_std);
                end
            end
            
        end
        
        function obj = calcprop(obj)
            gasprop     = getGasProp(obj.total.T, obj.MassFrac);
            obj.R       = gasprop(3);
            obj.gamma   = gasprop(2);
            obj.cp      = gasprop(1);
            if ~isempty(obj.V)
                obj.rho     = obj.static.p/(obj.R * obj.static.T);
                obj.rho_total   = obj.total.p/(obj.R * obj.total.T);
                V_abs       = sqrt(obj.V^2 + obj.c_w^2);
                obj.area    = obj.mdot/(obj.rho * obj.V);
                %obj.area   = obj.mdot/(obj.rho_total * obj.V);
                obj.M       = V_abs/sqrt(obj.gamma * obj.R * obj.static.T);
                obj.a       = sqrt(obj.gamma * obj.R * obj.static.T);

                if obj.rho < 0
                    error(['Negative density (rho=' num2str(obj.rho) 'kg/m^3) found for station ' obj.name ', static pressure =' num2str(obj.static.p) 'Pa, static temperature =' num2str(obj.static.T) 'K, gas constant = ' num2str(obj.R) 'J/kg/K.'])
                end
            end
            calcHubTip(obj);
        end
        
        function obj = updateTotal(obj, total)
            obj.total = total;
            totaltostatic(obj);
        end
        
        function updateStatic(obj, static)
            obj.static = static;
            if ~isempty(obj.V) && ~isempty(obj.c_w)
                V_abs           = sqrt(obj.V^2 + obj.c_w^2);
                obj.total.T    = obj.static.T + (0.5 * V_abs^(2) / obj.cp);
                obj.a           = sqrt(obj.gamma * obj.R * obj.static.T);
                obj.M           = V_abs/sqrt(obj.gamma * obj.R * obj.static.T);
                obj.total.p    = obj.static.p * ((1 + 0.5 * (obj.gamma - 1) * obj.M^2)^(obj.gamma/(obj.gamma-1)));
                obj.rho         = obj.static.p/(obj.R * obj.static.T);
                obj.rho_total   = obj.total.p/(obj.R * obj.total.T);
                obj.area        = obj.mdot/(obj.rho * obj.V);
                %obj.area        = obj.mdot/(obj.rho_total * obj.V);
                calcHubTip(obj);
            end
        end
        
        function obj = updateCw(obj, c_w)
            obj.c_w = c_w;
            totaltostatic(obj);
        end
        
        function obj = updateMassFrac(obj, MassFrac)
            obj.MassFrac = MassFrac;
            totaltostatic(obj);
        end
        
        function obj = updateV(obj, V)
            obj.V = V;
            totaltostatic(obj);
        end
        
        function obj = updatermean(obj, r_mean)
%             disp(['r_mean  of station ' obj.name ' is set to ' num2str(r_mean,3) ' m by updatermean.'])
            obj.r_mean = r_mean;
            calcHubTip(obj);
        end
        
        function obj = updatexloc(obj, x_loc)
            obj.x_loc = x_loc;
        end
        
        function obj = setBleedDir(obj, bleedDir)
            obj.bleed_dir = bleedDir;
        end
        
        function obj = updatemdot(obj, mdot)
            obj.mdot    = mdot;
            totaltostatic(obj);
        end
        
        function obj = updateStation(obj, name, number, static, total, mdot, V)
			obj.name    = name;
			obj.number  = number;
			obj.static  = static;
			obj.total   = total;
            obj.mdot    = mdot;
            obj.V       = V;
        end
        
        function obj = updateName(obj, name)
            obj.name    = name;
        end
        
        function obj = updateNumber(obj, number)
            obj.number  = number;
        end
        
        function obj = calcHubTip(obj)
            if ~isempty(obj.area) && ~isempty(obj.r_mean)
                h   = obj.area/(2 * pi() * obj.r_mean);
                obj.r_hub = obj.r_mean - 0.5*h;
                obj.r_tip = obj.r_mean + 0.5*h;
            end
        end
	end
end
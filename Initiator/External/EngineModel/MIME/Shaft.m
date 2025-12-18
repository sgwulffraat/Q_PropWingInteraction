classdef Shaft < Component
    properties
        number;         % Shaft number, outermost Shaft = 1, increasing inward
        RPM=3000;      % Rotational speed in rotations per minute
        efficiency=1;   % mechanical efficiency
        stations;       % Array containing all Shaft stations
        radius_ratio;   % inner radius divided by outer radius (used only for innermost shaft)
        diameter_inner; % inner shaft diameter
        innermost=false;% true only for innermost shaft (default false)
        shaftspacing;   % radial spacing between shafts (inner radius of outer shaft minus outer radius of inner shaft) [m]
    end
    
    methods
        function obj = Shaft(name, number, efficiency, shaftspacing)
            obj@Component(name);
            obj.number = number;
            obj.efficiency = efficiency;
            obj.shaftspacing = shaftspacing;
            
        end
        
        function obj = aerocalc(obj, flow_obj)
            rpm_lim = [];
            for i=1:length(obj.stations)
                foundx=false;
                j = 1;
                if ~isempty(obj.stations(i).rpm_lim)
                    %rpm_lim(i) = obj.stations(i).rpm_lim;
                    rpm_lim = [rpm_lim, obj.stations(i).rpm_lim];
                end
            
            
                while foundx==false && j <= length(flow_obj.stations)
                    if flow_obj.stations(j).number == obj.stations(i).flowstation
                        x_loc(i) = flow_obj.stations(j).x_loc;
                        foundx=true;
                    else
                        j=j+1;
                    end
                end
            end          
            
            
            %% Set shaft RPM to minimum of the station maximum RPM limits
            obj.RPM = min(rpm_lim);
            
            obj.length = max(x_loc) - min(x_loc);  
            
            
            %% Check for material specification, default to steel if not defined
            if isempty(obj.material)
%                 disp(['Material for Shaft ' obj.name ' not set, defaulting to steel.']);
                obj.material = 'steel';
            end
            
            getdensity(obj);
            
            %% Sum total supplied work on shaft
            power_tot = 0;
            
            for i=1:length(obj.stations)
                if obj.stations(i).direction == 1
                    power_tot = power_tot + obj.stations(i).power;
                end
            end
            
            
            %% Calculate torque loads
            omega = obj.RPM * 2*pi() / 60;
            T = power_tot/omega; % Onat & Klees (1979) and Pera et al. (1977) quote this with an extra factor J in here, however, assuming J is the torsion constant, this does not work out in terms of dimensional analysis        
            
            
            %% Switch design method based on setting of 
            if obj.innermost == true
                obj.diameter = ((16*T)/(pi() * obj.tau_yield * (1- obj.radius_ratio^4)))^(1/3); % Source Onat & Klees (1979)
                obj.diameter_inner = obj.diameter * obj.radius_ratio;        

            else
                d_outer_eq =  @(d_o) ((16*T)/(pi() * obj.tau_yield * (1- (obj.diameter_inner/d_o)^4)))^(1/3) - d_o;
                obj.diameter = fzero(d_outer_eq, [1.00001*obj.diameter_inner, 20]);

            end
        end
        
        
        function mymass = getmass(obj)            
            %% Mass estimate according to Pera et al. (1977)
            
            %% Check for material specification, default to steel if not defined
            if isempty(obj.material)
%                 disp(['Material for Shaft ' obj.name ' not set, defaulting to steel.']);
                obj.material = 'steel';
            end
            
            getdensity(obj);
            
            %% Sum total turbine work on shaft
            power_tot = 0;
            
            for i=1:length(obj.stations)
                if obj.stations(i).direction == 1
                    power_tot = power_tot + obj.stations(i).power;
                end
            end
            
            
            %% Calculate torque loads
            omega = obj.RPM * 2*pi() / 60;
            T = power_tot/omega; % Onat & Klees (1979) and Pera et al. (1977) quote this with an extra factor J in here, however, assuming J is the torsion constant, this does not work out in terms of dimensional analysis
             
            
%             %% Switch design method based on setting of 
%             if obj.innermost == true
%                 obj.diameter = ((16*T)/(pi() * obj.tau_yield * (1- obj.radius_ratio^4)))^(1/3); % Source Onat & Klees (1979)
%                 obj.diameter_inner = obj.diameter * obj.radius_ratio;
%             else
%                 greenlight = false;
%                 if isempty(obj.diameter)
%                     d_o_old = obj.diameter_inner + 0.001; % Set initial thickness estimate to 1mm
%                 else
%                     d_o_old = obj.diameter;
%                 end
%                 n=0;
%                 while greenlight == false &&  n <50
%                     n=n+1;
%                     d_o = ((16*T)/(pi() * obj.tau_yield * (1- (obj.diameter_inner/d_o_old)^4)))^(1/3);
%                     if abs((d_o / d_o_old)-1) < 0.01
%                         obj.diameter = d_o;
%                         obj.radius_ratio = obj.diameter_inner/obj.diameter;
%                         greenlight = true;
%                     else
%                         d_o_old = 0.5*(d_o_old + d_o);
%                     end
%                 end
%             end
            %% Switch design method based on setting of 
            if obj.innermost == true
                obj.diameter = ((16*T)/(pi() * obj.tau_yield * (1- obj.radius_ratio^4)))^(1/3); % Source Onat & Klees (1979)
                obj.diameter_inner = obj.diameter * obj.radius_ratio;
                         

            else
%                 greenlight = false;
%                 if isempty(obj.diameter)
%                     d_o_old = obj.diameter_inner + 0.001; % Set initial thickness estimate to 1mm
%                 else
%                     d_o_old = obj.diameter;
%                 end
% 
%                 options = optimoptions('fsolve', 'Display', 'off');
%                 obj.diameter = fsolve(@(d_o)(((16*T)/(pi() * obj.tau_yield * (1- (obj.diameter_inner/d_o)^4)))^(1/3)-d_o), d_o_old, options);
                if ~isempty(T) && ~isempty(obj.tau_yield) && ~isempty(obj.diameter_inner)
                    d_outer_eq =  @(d_o) ((16*T)/(pi() * obj.tau_yield * (1- (obj.diameter_inner/d_o)^4)))^(1/3) - d_o;
                    obj.diameter = fzero(d_outer_eq, [1.001*obj.diameter_inner, 10]);
                elseif ~isempty(obj.radius_ratio)
                    obj.diameter = obj.diameter_inner /obj.radius_ratio;
                else
                    obj.diameter = [];
                end
                obj.radius_ratio = obj.diameter_inner/obj.diameter; 
                
                
            end
             
            %% Calculate mass
            obj.mass = obj.length * obj.density * pi() * obj.diameter^2 * 0.25 *(1 - obj.radius_ratio^2); % Source Onat & Klees 1979
              
            
            
            %% Write away output
            mymass = obj.mass;
        end
    end
    
end
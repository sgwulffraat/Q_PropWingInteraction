classdef Axialturbine < Aerocomponent
    %% Axialturbine
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-03-14
    % halbemulder@gmail.com
    %-----------------------
    % 2017-03-16 - Re-activated turbine RPM limiter
    % 2017-03-14 - Temporarily deactivated turbine RPM limiter
    % 2017-03-03 - described version (?)
    properties
        Shaft;              % Shaft to which Component is mounted (outermost Shaft = 1, increasing number for more inward shafts)
        Nstage;             % [-] number of stages in turbine
        RPM;                % [rev/min] Component RPM (possibly obselete if available from Shaft?)
        power;              % [W] Component power generation
        diameter_inflow_i;  % [m] inflow inner diameter
        diameter_inflow_o;  % [m] inflow outer diameter
        diameter_outflow_i; % [m] outflow inner diameter
        diameter_outflow_o; % [m] outflow outer diameter
        stages;             % Array containing the stages
        station_in;         % Turbine Inlet Station identifier
        station_out;        % Turbine outlet Station identifier
        efficiency;         % [-]Polytropic efficiency
        alpha_out;          % [rad] Component outflow angle
        V;                  % [m/s] Outflow axial velocity
        Nstage_set = false; % Boolean determining whether fixed number of stages should be used
        lambda_max = 6;     % [-] Maximum work coefficient, source AE4206 lecture slides L7S4
        lambda_min = 2;     % [-] Minimum work coefficient, source AE4206 lecture slides L7S4
        max_Nstage = 25;    % [-] Maximum allowable number of stages
        flow_object=[];     % Points to the core flow object
        flow_object_bleed=[]; % Points to the bleed flow object
    end
    methods
        function obj = Axialturbine(name, Flow, Shaft, station_in, station_out, efficiency, Nstage)
            obj@Aerocomponent(name, Flow);
            obj.Shaft = Shaft;
            obj.station_in = station_in;
            obj.station_out = station_out;
            obj.efficiency = efficiency;
            
                        
            if ~isempty(Nstage) && Nstage >= 1
                % Add stage number calculation routine            
                obj.Nstage = Nstage; % N.B. Temporary solution!
            else
                obj.Nstage = 1;
            end
            
            
            
            for i=1:obj.Nstage
                if i==1
                    station_in_ident = obj.station_in;
                else
                    station_in_ident = obj.station_in*100+i-1;
                end
                if i==obj.Nstage
                    station_out_ident = obj.station_out;
                else
                    station_out_ident = obj.station_in*100+i;
                end
                obj.stages{i}= Axturbinestage([obj.name '-stage' num2str(i)], obj.Flow, obj.Shaft, station_in_ident, station_out_ident, obj.efficiency);
            end
            %% Set first stage true/false
            if i==1
                setFirstStage(obj.stages{i}, true);
            else
                setFirstStage(obj.stages{i}, false);
            end
        end
        
        function mymass = getmass(obj)
            
            mymass = 0;
            for i=1:obj.Nstage
                mymass = mymass + getmass(obj.stages{i});
            end
            obj.mass=mymass;
            
        end
        
        function [obj] = rebuildstages(obj, Nstage)
            %% Set new number of stages if provided
            if ~isempty(Nstage)
                obj.Nstage = Nstage;
            end
            
            if ~isempty(obj.flow_object) && ~isempty(obj.flow_object_bleed)%% Find to-be-deleted station numbers
                if length(obj.stages) > obj.Nstage
                    %% Create list of new stage in- and outflow station numbers
                    statnr_new = [];
                    for i=1:obj.Nstage
                        if i==1
                            statnr_new = [statnr_new, obj.station_in];
                        else
                            statnr_new = [statnr_new, obj.station_in*100+i-1];
                        end
                        if i==obj.Nstage
                            statnr_new = [statnr_new, obj.station_out];
                        else
                            statnr_new = [statnr_new, obj.station_in*100+i];
                        end
                    end
                    statnr_new = unique(statnr_new);
                    %% Create list of new stage bleed in- and outflow station numbers
                    statnr_bleed_new = [];
                    for i=1:obj.Nstage
                        if i==1
                            statnr_bleed_new = [statnr_bleed_new, (obj.station_in) * 100 + 1, (obj.station_in) * 100 + 2];
                            
                        else
                            statnr_bleed_new = [statnr_bleed_new, (obj.station_in*100+i-1) * 100 + 1, (obj.station_in*100+i-1) * 100 + 2];
                        end
                    end
                    statnr_bleed_new = unique(statnr_bleed_new);
                    %% Create list of current stage in- and outflow station numbers (N.B. also check isempty stage_obj.duct_in for possible post-duct station!)
                    statnr_old = [];
                    for i=1:length(obj.stages)
                        statnr_old = [statnr_old, obj.stages{i}.station_in_ident, obj.stages{i}.station_out_ident];
                        if ~isempty(obj.stages{i}.duct_in)
                            statnr_old = [statnr_old, obj.stages{i}.duct_in.station_out];
                        end
                    end
                    statnr_old = unique(statnr_old);
                    %% Create list of current stage in- and outflow station numbers (N.B. also check isempty stage_obj.duct_in for possible post-duct station!)
                    statnr_bleed_old = [];
                    for i=1:length(obj.stages)
                        statnr_bleed_old = [statnr_bleed_old, (obj.stages{i}.station_in_ident) * 100 + 1, (obj.stages{i}.station_in_ident) * 100 + 2];
                    end
                    statnr_bleed_old = unique(statnr_bleed_old);

                    %% Delete to-be-deleted stations in main flow
                    tobedestroyed_indexes_main = [];
                    for i=1:length(obj.flow_object.stations)
                        if ismember(obj.flow_object.stations(i).number, statnr_old) && ~ismember(obj.flow_object.stations(i).number, statnr_new)
                            tobedestroyed_indexes_main = [tobedestroyed_indexes_main, i];
                        end
                    end
                    obj.flow_object.stations(tobedestroyed_indexes_main) = [];

                    %% Delete to-be-deleted stations in bleed flow
                    tobedestroyed_indexes_bleed = [];
                    for i=1:length(obj.flow_object_bleed.stations)
                        if ismember(obj.flow_object_bleed.stations(i).number, statnr_bleed_old) && ~ismember(obj.flow_object_bleed.stations(i).number, statnr_bleed_new)
                            tobedestroyed_indexes_bleed = [tobedestroyed_indexes_bleed, i];
                        end
                    end
                    obj.flow_object_bleed.stations(tobedestroyed_indexes_bleed) = [];
                end
                
            end
            
            %% Re-build stages array
            if obj.Nstage ~= length(obj.stages)
                for i=1:obj.Nstage
                    if i==1
                        station_in_ident = obj.station_in;
                    else
                        station_in_ident = obj.station_in*100+i-1;
                    end
                    if i==obj.Nstage
                        station_out_ident = obj.station_out;
                    else
                        station_out_ident = obj.station_in*100+i;
                    end
                    obj.stages{i}= Axturbinestage([obj.name '-stage' num2str(i)], obj.Flow, obj.Shaft, station_in_ident, station_out_ident, obj.efficiency);
                    %% Set stage outflow angles
                    if i<obj.Nstage
                        alphaOutset(obj.stages{i}, []);
                    elseif i == obj.Nstage
                        alphaOutset(obj.stages{obj.Nstage}, obj.alpha_out);
                    end
                    
                    %% Set first stage true/false
                    if i==1
                        setFirstStage(obj.stages{i}, true);
                    else
                        setFirstStage(obj.stages{i}, false);
                    end
                end
                
                if obj.Nstage < length(obj.stages)
                    obj.stages = obj.stages(1:obj.Nstage);
                end
            end
            
                
            
                
            
            %% Delete to-be-deleted stations from core flow
        end
        
        function [P_gen, P_error, P_error_rel, rpm_lim] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, lambda)
            %% Actually calculate stage through-flow
            
            %% Set stage work coefficients
            for i=1:length(obj.stages)
                RPMset(obj.stages{i}, shaft_object.RPM);
                shaftDiaset(obj.stages{i}, shaft_object.diameter);
                lambdaset(obj.stages{i}, lambda);
            end
            
            %% Run all stages and collect generated power
            power_runner        = 0;
            length_runner       = 0;
            rpm_lim             = inf;
            for i=1:length(obj.stages)
                aerocalc_Pini_phi(obj.stages{i}, flow_object, flow_object_bleed);
                updateDshaft(obj.stages{i}.rotordisk, shaft_object.diameter);
                power_runner    = power_runner + obj.stages{i}.power;
                length_runner   = length_runner + obj.stages{i}.length;
                rpm_lim(obj.stages{i}.rpm_lim<rpm_lim)  = obj.stages{i}.rpm_lim;
            end
            obj.length          = length_runner;
            P_gen               = power_runner;
            
            %% Compare power yield to requirement and compute errors
            P_error     = P_gen - obj.power;
            P_error_rel = P_error / obj.power;
                
        end
        
        function [obj] = aerocalc_Pini(obj, flow_object, flow_object_bleed, shaft_object)
            %% Input parameters
            % obj                   - Object on which the function is performed
            % flow_object           - Object representing flow through the turbine
            % flow_object_bleed     - Object representing bleed air flow
            % shaft_object          - Object representing the turbine shaft
            %% Convergence algorithm: Bisection            
            obj.flow_object = flow_object;
            obj.flow_object_bleed = flow_object_bleed;
            
            %% Find required power
            Psum = 0;
            for i=1:length(shaft_object.stations)
                if shaft_object.stations(i).direction == -1 && shaft_object.stations(i).number ~= obj.station_in
                    Psum = Psum + shaft_object.stations(i).power;
                elseif shaft_object.stations(i).direction == 1 && shaft_object.stations(i).number ~= obj.station_in
                    Psum = Psum - shaft_object.stations(i).power;
                end
            end
            obj.power   = Psum;
            obj.RPM     = shaft_object.RPM;
            
            
            %% Load inflow station relevant properties
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in
                    station_in = flow_object.stations(i); %#ok<*PROPLC>
                elseif flow_object.stations(i).number == obj.station_out
                    station_out = flow_object.stations(i); %#ok<*PROPLC>
                end
            end
            mdot_in = station_in.mdot;
            cp_in   = station_in.cp;
            r_m_in  = station_in.r_mean;
            V_ax_in = station_in.V;
            
            
            %% Estimate total temperature jump (without cooling)
            deltaTt_est = obj.power/(obj.efficiency * mdot_in * cp_in);
            
            %% Determine number of stages required if unspecified or set to a default value of 1
            if isempty(obj.Nstage) || obj.Nstage == 1
                %% Find single-stage deltaTt_stage using mean work coefficient
                RPMset(obj.stages{1}, obj.RPM);
                lambdaset(obj.stages{1}, mean([obj.lambda_min, obj.lambda_max])); % Estimate using average instead of maximum value due to the temperature jump being influenced by cooling as well as power generation
                aerocalc_Pini_phi(obj.stages{1}, flow_object, flow_object_bleed);
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.stages{1}.station_out_ident
                        first_stage_outflow = flow_object.stations(i);
                        break
                    end
                end
                deltaTt_first_stage = station_in.total.T - first_stage_outflow.total.T;

                %% Estimate Nstage
                obj.Nstage  = ceil(deltaTt_est / deltaTt_first_stage);
                %% Check calculated number of stages within limits
                if obj.Nstage < 1
%                     warning(['Calculated number of stages (' num2str(obj.Nstage) ') lies below the minimum of 1 stage. Therefore, the number of stages is set to 1.']);
                    obj.Nstage  = 1;
                elseif obj.Nstage > obj.max_Nstage
%                     warning(['Calculated number of stages (' num2str(obj.Nstage) ') exceeds the maximum of ' num2str(obj.max_Nstage,3) ' stages. Therefore, the number of stages is set to ' num2str(obj.max_Nstage,3) '.']);
                    obj.Nstage = obj.max_Nstage;
                end

                %% Rebuild stations array
                rebuildstages(obj, obj.Nstage);
            end
            
            %% Evaluate P_req within bracket (lambda_min, lambda_max) for Nstage
            bracket_found       = false;
            bisection_results   = [obj.lambda_min, 0; obj.lambda_max, 0];
            prev_jump           = [];
%             %% Update bracket upper limit to limit too extreme flow deflection
%             flow_turn_rat_max   = 6;   % [-] Assume maximum flow turning of 6 times the axial velocity
%             U_2                 = station_in.r_mean * 2 * pi() * obj.RPM/60;    % [m/s] Assume constant mean radius over rotor, initially assume mean radius also constant over stator
%             phi_2               = station_in.V/U_2;                                    % [-] Assume axial velocity constant over stator
%             if phi_2 < obj.stages{1}.phi_min
%                 phi_2   = obj.stages{1}.phi_min;
%             elseif phi_2 > obj.stages{1}.phi_max
%                 phi_2   = obj.stages{1}.phi_max;
%             end
%             lambda_lim          = flow_turn_rat_max * 2 * phi_2;    % [-] 
%             if bisection_results(2,1) > lambda_lim %&& lambda_lim > min(bisection_results(:,1))
%                 bisection_results(2,1) = lambda_lim;
% %                 warning(['Maximum flow turning ratio exceeded (tangential flow velocity component change should not exceed ' num2str(flow_turn_rat_max,3) ' times the axial velocity). Maximum load coefficient set to ' num2str(lambda_lim,3) '.']);
%             end
            
            %% Evaluate bracket
            while bracket_found ~= true
                %% Evaluate for lambda_min
                [~, ~, bisection_results(1,2),~] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, bisection_results(1,1));
                
                    
                %% Evaluate for lambda_max
                max_found = false;
                while max_found ~= true
                    try
                        [~, ~, bisection_results(2,2),~] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, bisection_results(2,1));
                        max_found = true;
                    catch err_maxlambda
                        bisection_results(2,1) = (bisection_results(2,1)-bisection_results(1,1))*0.9+bisection_results(1,1); % Try a slightly lower value for the maximum work coefficient
                    end
                end

                
                %% If within bracket, continue
                if bisection_results(1,2)*bisection_results(2,2)<0
                    bracket_found = true;
                elseif bisection_results(1,2)>0 && bisection_results(2,2)>0
                    %% First compare against ping-pong behaviour, if detected, select closest option
                    if ~isempty(prev_jump) && prev_jump(1) == 1 
%                         warning(['As the current number of stages would result in an excess of generated power, but the previous number of stages ended up too low, the closest of the two options is selected.']);
                        if abs(prev_jump(2)) < abs(min(bisection_results(:,2)))
                            rebuildstages(obj, obj.Nstage - prev_jump(1));
                            bisection_results(1,1) = 0.99*bisection_results(1,1);
%                             bisection_results(2,1) = 1.01*bisection_results(2,1);
                        end
%                         break
                    end
                    
                    %% If generated power is overestimated for both cases, lower number of stages if possible, if Nstage==1 then continue
                    if obj.Nstage == 1
% %                         warning(['Number of stages for ' obj.name ' already is at 1 and thus cannot be decreased further, while the minimum amount of power generated still exceeds the requirement.']);
%                         break
                        bisection_results(1,1) = 0.9*bisection_results(1,1);
%                         if isempty(obj.stages{1}.r_m_in_req)
%                             obj.stages{1}.r_m_in_req = station_in.r_mean;
%                         else
%                             obj.stages{1}.r_m_in_req = 0.9 * obj.stages{1}.r_m_in_req;
%                         end
                    else
                        prev_jump   = [-1, min(bisection_results(:,2))] ;    % Indicates that this jump decreased the number of stages as well as the closest obtained error
                        rebuildstages(obj, obj.Nstage - 1);
                    end
                    
                elseif bisection_results(1,2)<0 && bisection_results(2,2)<0
                    %% First compare against ping-pong behaviour, if detected, select closest option
                    if ~isempty(prev_jump) && prev_jump(1) == -1 
%                         warning(['As the current number of stages would result in a lack of generated power, but the previous number of stages ended up with an excess, the closest of the two options is selected.']);
                        if abs(prev_jump(2)) < abs(max(bisection_results(:,2)))
                            rebuildstages(obj, obj.Nstage - prev_jump(1));
%                             bisection_results(1,1) = 0.99*bisection_results(1,1);
%                             bisection_results(2,1) = 1.01*bisection_results(2,1);
                        end
%                         break
                    end
                    %% If generated power is underestimated for both cases, increase number of stages
                    if obj.Nstage < obj.max_Nstage
                        rebuildstages(obj, obj.Nstage + 1);
                        prev_jump   = [1, max(bisection_results(:,2))];      % Indicates that this jump increased the number of stages as well as the closest obtained error
                    else
                        warning(['Number of stages for ' obj.name ' already is at or over the maximum allowable number of stages (' num2str(obj.max_Nstage) ') and thus cannot be increased further, while the maximum amount of power generated still remains below the requirement.']);
                        break
                    end
                    
                end
            end
            
            %% Run bisection convergence to find optimal value of lambda within bracket
            P_error_rel = max(abs(bisection_results(:,2)));     % [-] Initial guess for relative error
            lambda      = mean(bisection_results(:,1));         % [-] Initial guess for work coefficient
            res_log     = [];                                   % Empty matrix to log results for plotting purposes
            max_err     = 0.01;                                 % [-] Maximum allowable error (set to 1%)
            min_step    = 0.005;                                % [-] Minimum relative bracket size (bracket width/mean val, set to 0.5%)
            if bisection_results(1,2)>0 && bisection_results(2,2)>0
                lambda  = min(bisection_results(:,1));
                [P_gen, ~, P_error_rel, rpm_lim] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, lambda);
                
                
            elseif bisection_results(1,2)<0 && bisection_results(2,2)<0
                lambda  = max(bisection_results(:,1));
                [P_gen, ~, P_error_rel, rpm_lim] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, lambda);
            elseif abs(P_error_rel)< max_err
                [P_gen, ~, P_error_rel, rpm_lim] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, lambda);
            else
                while abs(P_error_rel)>= max_err
                    [P_gen, ~, P_error_rel, rpm_lim] = calcstages(obj, flow_object, flow_object_bleed, shaft_object, lambda);
                    res_log = unique([res_log; lambda, P_gen], 'rows');
                    if abs(P_error_rel)<max_err    % Convergence obtained
                        break
                    elseif abs((bisection_results(1,1) - bisection_results(2,1))/mean(bisection_results(:,1)))<min_step

                        break
                    elseif P_error_rel * bisection_results(1,2) >0
                        bisection_results(1,:)  = [lambda, P_error_rel];
                    else
                        bisection_results(2,:)  = [lambda, P_error_rel];
                    end
                    lambda  = mean(bisection_results(:,1));
                end
            end
            
            
            %% Reload outflow station relevant properties
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_out
                    station_out = flow_object.stations(i); %#ok<*PROPLC>
                end
            end
            
%             %% Determine new rpm_lim
% %             r_min   = 0.5*sqrt(station_out.area/pi()) * 1.1; % 10% larger than the area corresponding to a 0 hub diameter
% %             rpm_lim = 0.8*obj.RPM * sqrt(Psum/P_gen) * (lambda /min([obj.lambda_min, obj.lambda_max]));
%             rpm_lim = obj.RPM * sqrt(Psum/P_gen) * (lambda /min([obj.lambda_min, obj.lambda_max]));


            %% Set turbine power to generated power
            obj.power = P_gen;
            
            %% Write away RPM_lim
            flownumber = flow_object.number;
            iswritten=false;
            for i=1:length(shaft_object.stations)
                if shaft_object.stations(i).number == obj.station_in
                    shaft_object.stations(i).power = obj.power;
                    shaft_object.stations(i).direction = 1;
                    shaft_object.stations(i).Flow = flownumber;
                    shaft_object.stations(i).flowstation = obj.station_in;
                    shaft_object.stations(i).rpm_lim = rpm_lim;
                    iswritten = true;
                end
            end
            
            if iswritten==false
                shaft_station = Shaftstation(['Shaft ' obj.name], obj.station_in, obj.power, 1, obj.station_in, flownumber);
                shaft_station.rpm_lim = rpm_lim;
                shaft_object.stations = [shaft_object.stations, copy(shaft_station)];
            end            
            
            
        end
        
        function [obj] = setVaxOut(obj, Vax)
            if Vax >0
                obj.V = Vax;
%             else
%                 warning(['Failed to set axial outflow velocity of ' obj.name ' to ' num2str(Vax, 3) '[m/s], value must be a non-zero, positive number. Outflow velocity left at current value of ' num2str(obj.V,3) '[m/s].']);
            end
        end
        
        function [obj] = setAlphaOut(obj, alpha_out)
            if ~isempty(alpha_out) && strcmp(class(alpha_out), 'double') && (-0.5*pi() < alpha_out < 0.5*pi())
                obj.alpha_out = alpha_out;
%             else
%                 warning([ obj.name ' absolute outflow angle setting unchanged due to given input not being valid.']);
            end
        end
        
        
        
    end
        

end
classdef Axialcompressor < Aerocomponent
    %% Axial compressor object
    %-----------------------
    % Author data:
    % H.A. Mulder, 2017-02-25
    % halbemulder@gmail.com
    %-----------------------
    % N.B. Assumes air as the working fluid! Possibly introduce a switch
    % based on a Flow property
    properties
        Shaft;              % Shaft to which Component is mounted (outermost Shaft = 1, increasing number for more inward shafts)
        Nstage=1;           % number of stages in compressor
        RPM;                % Component RPM (defaults to 1 if unavailable)
        power;              % Component power consumption
        diameter_inflow_i;  % inflow inner diameter
        diameter_inflow_o;  % inflow outer diameter
        diameter_outflow_i; % outflow inner diameter
        diameter_outflow_o; % outflow outer diameter
        designtype;         % used design philosophy (CHD - constant hub diameter, CTD - constant tip diameter, CMD - constant mean diameter, CHT - constant hub-tip ratio)
        type;               % 'fan' or 'compressor'
        stages;             % Array of Axcompressorstage objects
        igv=[];             % Contains IGV object if required 
        duct_in=[];         % Contains inflow duct if required
        PR;                 % Pressure ratio over entire compressor
        PR_stage;           % Pressure ratio over each stage
        station_in;         % Compressor Inlet Station identifier
        station_out;        % Compressor outlet Station identifier
        flow_object;        % contains the appropriate Flow object
        efficiency;         % Polytropic efficiency of stage
        V_ax;               % Axial velocity (assumed constant)
        V_ax_fac=1;         % [-] Outflow axial velocity factor
        alpha_out;          % [rad] Outflow angle
        inflow_stations;    % Vector of stage inflow station identifiers
        outflow_stations;   % Vector of stage outflow station identifiers
        r_m_out_req = [];   % [m] Required mean outflow radius
    end
    
    methods
        function obj = Axialcompressor(name, Flow, station_in, station_out, Shaft, type, efficiency, PR, V_ax, material, Nstage)
            %% Load input values
            obj@Aerocomponent(name, Flow);
            obj.Shaft = Shaft;
            obj.type = type;
            obj.station_in = station_in;
            obj.station_out = station_out;
            obj.efficiency = efficiency;
            obj.PR = PR;
            obj.V_ax = V_ax;
            obj.material = material;
            if ~isempty(Nstage)
                obj.Nstage = Nstage;
            end
            
            
            %% Design type decision
            % N.B. current assignment for testing purposes only!
            switch obj.type
                case 'fan'
                    obj.designtype = 'CTD';
                case 'compressor'
                    obj.designtype = 'CMD';
                otherwise
                    obj.designtype = 'CMD';
            end
            
            
            %% build stages
            obj = buildstages(obj);
            

        end
        
        function mymass = getmass(obj)
            
            
            mymass = 0;
            for i=1:obj.Nstage
                mymass = mymass + getmass(obj.stages{i});
            end
            if ~isempty(obj.igv)
                mymass = mymass + getmass(obj.igv);
            end
            if ~isempty(obj.duct_in)
                mymass = mymass + getmass(obj.duct_in);
            end
            obj.mass=mymass;
        end
        
        function obj = rebuildstages(obj)
            %% clear out old stage array
            obj.stages=[];
            %% build stages
            obj = buildstages(obj);
            
        end
        
        function obj = buildstages(obj)
            %% Determine stage pressure ratios
            % According to current "compression.m" practice
            obj.PR_stage = obj.PR^(1/obj.Nstage);
            

            
            lambda = 1;

            %% Create stages    
            obj.inflow_stations = [];
            obj.outflow_stations = [];
            Lambda = 0.5*ones(1,obj.Nstage);
            for i=1:obj.Nstage
                if i==1 && isempty(obj.igv) && isempty(obj.duct_in)
                    station_in_ident    = obj.station_in;
                    firststage          = true;
                    Lambda(i)           = 0.5;
                    
                else
                    station_in_ident    = obj.station_in*100+i-1 + length(obj.igv) + length(obj.duct_in);
                    firststage          = false;
                    Lambda(i)           = 0.5; 
                end
                if i==obj.Nstage
                    station_out_ident   = obj.station_out;
                    laststage           = true;
                else
                    station_out_ident   = obj.station_in*100+i + length(obj.igv) + length(obj.duct_in);
                    laststage           = false;
                end
                obj.stages{i}= Axcompressorstage([obj.name ' stage ' num2str(i)], obj.Flow, obj.Shaft, obj.type, station_in_ident, station_out_ident, obj.PR_stage, obj.efficiency, obj.V_ax, obj.material, obj.designtype, lambda, firststage, laststage, Lambda(i));
                obj.inflow_stations     = [obj.inflow_stations, station_in_ident];
                obj.outflow_stations    = [obj.outflow_stations, station_out_ident];
            end
            if (~isempty(obj.igv) && isempty(obj.duct_in))  || (isempty(obj.igv) && ~isempty(obj.duct_in))
                obj.inflow_stations     = [obj.station_in, obj.inflow_stations];
                obj.outflow_stations    = [obj.station_in*100+1, obj.outflow_stations];
            elseif ~isempty(obj.igv) && ~isempty(obj.duct_in)
                obj.inflow_stations     = [obj.station_in, obj.station_in*100+1, obj.inflow_stations];
                obj.outflow_stations    = [obj.station_in*100+1, obj.station_in*100+2, obj.outflow_stations];
            end
            
        end
        
        function [obj] = aerocalc_Pini2(obj, flow_object, flow_object_bleed, shaft_object, prev_component)
            %% Method to calculate the aerodynamic and geometric properties based on the methods suggested by Pini (2016) and Farokhi (2014)
            obj.flow_object = flow_object;
            obj.RPM = shaft_object.RPM;
            rpm_lim = [];
            
            %% Define range of acceptable flow and work coefficients
            lambda_max  = 1.2; % PiniL7S4
            lambda_min  = 0.6; % PiniL7S4

            

            %% Find inflow station
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_in
                    station_in = flow_object.stations(i); %#ok<*PROPLC>
                end
            end
            
            
            %% Calculate total compressor in- and outlet properties
            total_out.p = obj.PR * station_in.total.p; % [Pa]
            n           = 1/obj.efficiency*((station_in.gamma-1)/station_in.gamma); % N.B. Polytropic efficiency!
            temp_rat    = obj.PR^n;
            total_out.T = temp_rat * station_in.total.T; % [K]
            
            %% Assume temperature distribution over stages
            delta_T_tot     = total_out.T - station_in.total.T; % [K]
            
            
            %% Set ouflow axial velocity
            obj.V_ax = station_in.V*obj.V_ax_fac;
            
            %% Display whether outflow angle is specified
            if isempty(obj.alpha_out)
                outflow_whirl = station_in.c_w; %% Potentially update to outflow angle?
            else
                outflow_whirl = obj.V_ax * tan(obj.alpha_out);
            end


            %% Calculate number of stages if required
            igv_prev = false; % Work-around
            duct_prev = false; % Work-around
            if (isempty(obj.Nstage) || obj.Nstage == 1)
                %% Calculate first stage rotor
                % Set first stage outflow ax velocity equal to inflow, work
                % coefficient to max
                stationset(obj.stages{1}, obj.station_in, []);
                outVaxset(obj.stages{1}, station_in.V);     % [m/s] Assume constant axial velocity
                lambdaset(obj.stages{1}, lambda_max);       % [-] Assume maximum allowable work coefficient (should yield minimum stage number estimate)
                rmoutset(obj.stages{1}, []);                % [m] Do not assume a pre-specified required mean outflow radius.
                RPMset(obj.stages{1}, shaft_object.RPM);
                rotorcalc_Pini_phi(obj.stages{1}, flow_object, []);
                
                
                
                
                %% Calculate first stage stator, assuming repeating stage (equal r_mean, alpha_out=alpha_in, V_ax)
                alphaOutset(obj.stages{1}, []);
                statorcalc_Pini_phi(obj.stages{1}, flow_object, flow_object_bleed);
                
                
                %% Load stage outflow station
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.stages{1}.station_out_ident
                        station_stage_out = flow_object.stations(i);
                        break
                    end
                end
                
                %% Determine DeltaTt for this stage
                Ttin    = station_in.total.T;           % [K] Find inflow total temperature
                Ttout   = station_stage_out.total.T;    % [K] Find stage outflow total temperature
                
                %% Determine necessity of IGV's, add IGV "stage" if required (de-activated due to immplementation in stages)
                igv_prev = false; % Work-around

                
                %% Update previous component with new desired outflow angle
                if ~isempty(prev_component)
                    if isa(prev_component, 'Fan')
                        % Possible improvement: check whether compressor
                        % inflow station is the core (logical) or bypass
                        % outflow station, and set the appropriate outflow
                        % angle based on this check
                        setAlphaOut(prev_component, obj.stages{1}.alpha_in_r, []);
                    elseif isa(prev_component, 'Axialcompressor')
                        setalphaOut(prev_component, obj.stages{1}.alpha_in_r);
                        if ~isempty(obj.stages{1}.r_m_in_req) && obj.stages{1}.r_m_in_req > station_in.r_hub && obj.stages{1}.r_m_in_req < station_in.r_tip 
                            setrmOut(prev_component, obj.stages{1}.r_m_in_req);
                        else
                            setrmOut(prev_component, []);
                        end
                    end
                end
                
                %% Add inflow duct if required (de-activated due to implementation in stages)
                duct_prev = false; % Work-around

                
                %% Determine required Nstages
                obj.Nstage  = ceil(delta_T_tot/(Ttout-Ttin));   % [-] Estimate required number of stages based on first stage temperature jump
                obj.Nstage(obj.Nstage<1)    = 1;                % [-] Assume minimum number of 1 stage per compressor
                obj.Nstage(obj.Nstage>25)   = 25;               % [-] Assume maximum number of 25 stages per compressor
%                 disp([obj.name ' is found to need ' num2str(obj.Nstage) ' stages based on the observed temperature jump.'])
                resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev);
            end

            station_out_obj=[];
            for i=1:length(flow_object.stations)
                if flow_object.stations(i).number == obj.station_out
                    station_out_obj = flow_object.stations(i);
                    break
                end
            end


            %% Find working number of stages
            bracket_found       = false;
            bisection_matrix    = [lambda_min, 0; lambda_max, 0];
            prev_jump           = [];
            
            %% Iterate for proper bracket
            while bracket_found ~= true
                station_out_obj=[];
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.station_out
                        station_out_obj = flow_object.stations(i);
                        break
                    end
                end
                [~, ~, bisection_matrix(1,2), ~, ~] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, bisection_matrix(1,1), outflow_whirl, station_out_obj);
                [~, ~, bisection_matrix(2,2), ~, ~] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, bisection_matrix(2,1), outflow_whirl, station_out_obj);
                if bisection_matrix(1,2) * bisection_matrix(2,2) <0
                    bracket_found = true;
                elseif bisection_matrix(1,2) >0 && bisection_matrix(2,2)>0 && obj.Nstage>1
%                     if isempty(prev_jump) || prev_jump(1) == -1     % If this was the first jump, or the previous jump also decreased the number of stages
                    if isempty(prev_jump) || abs(prev_jump(2))>abs(min(bisection_matrix(:,2)))     % If this was the first jump, or the previous jump was not closer
                        prev_jump           = [-1, min(bisection_matrix(:,2))];
                        bracket_found       = false;
                        bisection_matrix    = [lambda_min, 0; lambda_max, 0];
                        obj.Nstage          = obj.Nstage-1;


                        resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev);
                    else
                        obj.Nstage          = obj.Nstage - prev_jump(1);
                        resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev);
                        break
                    end
                        
                elseif bisection_matrix(1,2) <0 && bisection_matrix(2,2)<0
                    if isempty(prev_jump) || abs(prev_jump(2))>abs(max(bisection_matrix(:,2)))     % If this was the first jump, or the previous jump was not closer
                        prev_jump           = [1, max(bisection_matrix(:,2))];
                        bracket_found       = false;
                        bisection_matrix    = [lambda_min, 0; lambda_max, 0];
                        obj.Nstage          = obj.Nstage+1;


                        resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev);
                    else
                        obj.Nstage          = obj.Nstage - prev_jump(1);

                        resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev);
                        break
                    end
                elseif bisection_matrix(1,2) >0 && bisection_matrix(2,2)>0 && obj.Nstage==1
%                     warning('Too large pressure ratio for single stage.')
                    

                    
                    break
                end        
            end
            
            %% Find appropriate work coefficient lambda
            PR_error    = max(abs(bisection_matrix(:,2)));
            lambda      = mean(bisection_matrix(:,1));
            res_log     = [];
            


            while abs(PR_error) >= 0.01
                [~, PR_act, PR_error, rpm_lim, power_runner] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, lambda, outflow_whirl, station_out_obj);
                res_log = unique([res_log; lambda, PR_act], 'rows');
                if abs(bisection_matrix(1,1) - bisection_matrix(2,1)) < 0.005 && abs(PR_error) >= 0.01
                    break
                elseif abs(PR_error) >= 0.01
                    if bisection_matrix(1,2) * bisection_matrix(2,2) >0 % If both outcomes are on the same side of the target pressure ratio
                        if abs(bisection_matrix(1,2))>abs(bisection_matrix(2,2))
                            [~, PR_act, ~, rpm_lim, power_runner] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, bisection_matrix(2,1), outflow_whirl, station_out_obj);
                        else
                            [~, PR_act, ~, rpm_lim, power_runner] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, bisection_matrix(1,1), outflow_whirl, station_out_obj);
                        end
                        res_log = unique([res_log; lambda, PR_act], 'rows');
                        break
                    else
                        if PR_error * bisection_matrix(1,2) > 0
                            bisection_matrix(1,:) = [lambda, PR_error];
                        else
                            bisection_matrix(2,:) = [lambda, PR_error];
                        end
                    end
                    lambda = mean(bisection_matrix(:,1));
                end
            end
            obj.power = power_runner;
            
            

            

            %% Update compressor length
            length_runner = 0;
            if ~isempty(obj.igv)
                length_runner = length_runner + obj.igv.length;
            end
            if ~isempty(obj.duct_in)
                length_runner = length_runner + obj.duct_in.length;
            end
            for i=1:length(obj.stages)
                length_runner = length_runner + obj.stages{i}.length;
            end
            obj.length  = length_runner;
            


            
            
            
            
            %% Write power to Shaft Station
            flowstation = obj.stages{obj.Nstage}.station_out_ident;
            flownumber = flow_object.number;
            iswritten = false;
            for i=1:length(shaft_object.stations)
                if shaft_object.stations(i).number == obj.station_in
                    shaft_object.stations(i)    = Shaftstation([obj.name '-Shaft-Station'], obj.station_in, obj.power, -1, flowstation, flownumber);
                    shaft_object.stations(i).rpm_lim        = rpm_lim;
                    iswritten = true;
                end
            end
            if iswritten == false
                shaft_station = Shaftstation([obj.name '-Shaft-Station'], obj.station_in, obj.power, -1, flowstation, flownumber);
                shaft_station.rpm_lim = rpm_lim;
                shaft_object.stations = [shaft_object.stations, copy(shaft_station)];
            end

        end
        
        
        
        function [obj] = resetStageStations(obj, flow_object, flow_object_bleed, igv_prev, duct_prev)
            %% Check for decrease in no of stages, remove appropriate stations if the case
                if length(obj.stages)>obj.Nstage || (~isempty(obj.igv) && igv_prev ) || (~isempty(obj.duct_in) && duct_prev)
                    %% Create list of new stage outflow stations
                    inflow_stations_new = [];
                    outflow_stations_new = [];
                    if ~isempty(obj.igv)
                        inflow_stations_new = [inflow_stations_new, obj.station_in];
                        outflow_stations_new = [outflow_stations_new, obj.station_in*100+1];
                    end
                    if ~isempty(obj.duct_in) && ~isempty(obj.igv)
                        inflow_stations_new = [inflow_stations_new, obj.station_in*100 + 1];
                        outflow_stations_new = [outflow_stations_new, obj.station_in*100+2];
                    elseif ~isempty(obj.duct_in) && isempty(obj.igv)
                        inflow_stations_new = [inflow_stations_new, obj.station_in];
                        outflow_stations_new = [outflow_stations_new, obj.station_in*100+1];
                    end
                    for i=1:obj.Nstage
                        if i==1 && isempty(obj.igv) && isempty(obj.duct_in)
                            station_in_ident    = obj.station_in;
                        else
                            station_in_ident    = obj.station_in*100+i-1+length(obj.igv)+length(obj.duct_in);
                        end
                        if i==obj.Nstage
                            station_out_ident   = obj.station_out;
                        else
                            station_out_ident   = obj.station_in*100+i+length(obj.igv)+length(obj.duct_in);
                        end
                        inflow_stations_new = [inflow_stations_new, station_in_ident]; %#ok<*AGROW>
                        outflow_stations_new = [outflow_stations_new, station_out_ident];
                    end
                    %% Add inflow duct and igv outflow station of to-be-deleted stations to the current outflow stations list
                    if length(obj.stages) > obj.Nstage
                        for i=obj.Nstage+1:length(obj.stages)
                            if ~isempty(obj.stages{i}.igv)
                                obj.outflow_stations = [obj.outflow_stations, obj.stages{i}.igv.station_out];
                            end
                            if ~isempty(obj.stages{i}.duct_in)
                                obj.outflow_stations = [obj.outflow_stations, obj.stages{i}.duct_in.station_out];
                            end
                        end
                    end
                    %% Delete to-be-deleted stations in main flow
                    tobedestroyed_indexes_main = [];
                    for i=1:length(flow_object.stations)
                        if ismember(flow_object.stations(i).number, obj.outflow_stations) && ~ismember(flow_object.stations(i).number, outflow_stations_new)
                            tobedestroyed_indexes_main = [tobedestroyed_indexes_main, i];
                        end
                    end
                    flow_object.stations(tobedestroyed_indexes_main) = [];
                    %% Delete to-be-deleted stations in bleed flow
                    tobedestroyed_indexes_bleed = [];
                    for i=1:length(flow_object_bleed.stations)
                        if ismember(flow_object_bleed.stations(i).number, obj.outflow_stations) && ~ismember(flow_object_bleed.stations(i).number, outflow_stations_new)
                            tobedestroyed_indexes_bleed = [tobedestroyed_indexes_bleed, i];
                        end
                    end
                    flow_object_bleed.stations(tobedestroyed_indexes_bleed) = [];
                end
                
                %% Rebuild stages for new obj.Nstage
                rebuildstages(obj);
        end
        
        
        function [obj] = setalphaOut(obj, alpha_out)
            obj.alpha_out = alpha_out;
        end
        
        function [obj] = setrmOut(obj, rm_out)
            obj.r_m_out_req = rm_out;
        end
        
        function [obj, PR_act, PR_error, rpm_lim, power_runner] = calcstages(obj, shaft_object, flow_object, flow_object_bleed, station_in, lambda, outflow_whirl, station_out_obj)
            %% Calculate each stage
            power_runner = 0;
            rpm_lim = [];
            if ~isempty(obj.duct_in)
                aerocalc(obj.duct_in, flow_object);
            end
            for i=1:obj.Nstage
                outVaxset(obj.stages{i}, obj.V_ax*obj.V_ax_fac^(i/obj.Nstage));
                lambdaset(obj.stages{i}, lambda);
                RPMset(obj.stages{i}, shaft_object.RPM);
                shaftDiaset(obj.stages{i}, shaft_object.diameter);
                
                %% Calculate stage i rotor

                if isempty(obj.igv) && i==1 %&& obj.Nstage>1
                    %% Ensure conformity to inflow flow angle
                    rotorcalc_Pini_phi(obj.stages{i}, flow_object, atan2(station_in.c_w, station_in.V));
                else
                    rotorcalc_Pini_phi(obj.stages{i}, flow_object, []);
                end
                updateDshaft(obj.stages{i}.rotordisk, shaft_object.diameter);

                %% Calculate stage i-1 stator (for i>1) or IGV (if present for i=1)
                if i>1
                    alphaOutset(obj.stages{i-1}, obj.stages{i}.alpha_in_r);
                    rmoutset(obj.stages{i-1}, obj.stages{i}.r_m_in_req);
                    statorcalc_Pini_phi(obj.stages{i-1}, flow_object, flow_object_bleed);
                elseif i==1 && ~isempty(obj.igv)
                    rmoutset(obj.igv, obj.stages{i}.r_m_in_req);
                    aerocalc(obj.igv, flow_object, obj.stages{1}.alpha_in_r, []);
                end
                %% Add stage lengths and power consumptions to length_runner and power_runner
                power_runner    = power_runner + obj.stages{i}.power;


                %% Update rpm limit if needed
                if ~isempty(obj.stages{i}.rpm_lim) && (isempty(rpm_lim) || obj.stages{i}.rpm_lim < rpm_lim)
                    rpm_lim = obj.stages{i}.rpm_lim;
                end
            end

            %% Calculate last stage stator based on outflow prescriptions
            outVaxset(obj.stages{obj.Nstage}, obj.V_ax);


            alphaOutset(obj.stages{obj.Nstage}, atan2(outflow_whirl, obj.V_ax));
            rmoutset(obj.stages{obj.Nstage}, obj.r_m_out_req);
            statorcalc_Pini_phi(obj.stages{obj.Nstage}, flow_object, flow_object_bleed);


            if isempty(station_out_obj)
                for i=1:length(flow_object.stations)
                    if flow_object.stations(i).number == obj.station_out
                        station_out_obj = flow_object.stations(i);
                        break
                    end
                end
            end

            %% Check pressure ratio
            PR_act      = station_out_obj.total.p/station_in.total.p;
            PR_error    =((PR_act-obj.PR)/obj.PR);
        end
        
        
        
        
        
    end
        

end
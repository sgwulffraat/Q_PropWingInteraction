classdef Blade < Component
    properties
        % To do: set modification access to internal only, create
        % modification methods for variables to automatically update e.g.
        % h_blade upon setting new values for diameter_i or diameter_o
        diameter_i;
        diameter_o;
        h_blade;
        AR;
        K;
        vol;
        chord;
        chordclearance = 0.17; % clearance in perunage of chord length, defaults to 17% (source: Pera et al., 1977)
        cooled=false;     % Boolean indicating whether the blade is cooled (default false)
    end
    
    methods
        function obj = Blade(name, diameter_i, diameter_o, AR, K, material)
            %% Input variables
            obj@Component(name);
            obj.diameter_i=diameter_i;
            obj.diameter_o=diameter_o;
            obj.AR=AR;
            obj.K=K;
            obj.material = material;
            %% Computed variable
            getmass(obj);

            
        end
        
        function obj = aerocalc_comp_Farokhi(obj, bladeheight, r_mean, tc_rats, solidity, Re_min, nu_in, M_rel, V_rel_in, beta_in, beta_out)
            %% Calculates compressor blade properties insprired by the method of Farokhi (2014)

            
            %% Find mean t/c-ratio
            if length(tc_rats)==1
                tc_mean = tc_rats;          % [-] Assume mean t/c ratio was provided or  constant t/c ratio over the entire blade
            elseif length(tc_rats) == 2
                tc_mean = mean(tc_rats);    % [-] Assume hub and tip t/c ratios are provided, changin linearly over the blade
            else
                tc_mean = 0.065;            % [-] If invalid input is given, default to 6.5%
            end
                
            obj.h_blade     = bladeheight;
            
            %% Determine mean chord c_m
            obj.chord     = Re_min * nu_in / V_rel_in; % [m] Minimum chord length
            
            %% Guess blade type
            if M_rel>=0.8
                blade_type = 'DCA'; % Assume double-circular arc blading for trans- or supersonic blades
            else
                blade_type = 'NACA65'; 
            end
            
            switch blade_type
                case 'DCA'
                    %% Guesstimate incidence angle
                    incidence_angle     = tc_mean;      % [rad] Guesstimate incidence angle by taking the mean t/c ratio
                    %% Find deviation angle
                    if M_rel >=1
                        shock_correction = deg2rad(2);  % [rad] Guesstimate shock correction at 2 degrees (Farokhi2014 pg 633) for supersonic relative Mach number
                    else
                        shock_correction = 0;
                    end
                    deviation_angle     = (beta_out-beta_in)/(4 * sqrt(solidity)) + shock_correction; % [rad] Deviation angle (Carter's rule, Farokhi2014 Eq. 8.208)
                    
                    %% Find blade leading, trailing and camber line angles
                    LE_angle        = beta_in - incidence_angle; 
                    TE_angle        = beta_out - deviation_angle;
                    camber_angle    = LE_angle - TE_angle;
                    
                    %% Determine stagger angle, axial chord
                    stagger_angle   = beta_in - incidence_angle - 0.5*camber_angle; % [rad] Blade stagger angle
                    chord_axial     = obj.chord * cos(stagger_angle);               % [m] Axial chord length
                    obj.length      = chord_axial * (1 +obj.chordclearance);        % [m] Blade + clearance axial length
                    
                case 'NACA65'
                    %% Store original solidity value
                    solidity_orig = solidity;
                    beta_in_deg     = rad2deg(beta_in);
                    beta_out_deg    = rad2deg(beta_out);
                    %% Load NACA65 data from Mellor graphs
                    profile_data  = createNACA65Data();
%                     solidities_avail    = [0.5, 0.75, 1, 1.25, 1.5];
                    solidities_avail=ones(1,length(profile_data));
                    for i=1:length(profile_data)
                        %solidities_avail = [solidities_avail, profile_data(i).solidity];
                        solidities_avail(i) = profile_data(i).solidity;
                    end
                    solidities_avail = unique(solidities_avail);
                    
                    %% Check solidity is included in the available steps, otherwise set to closest allowable value
                    if ~ismember(solidity, solidities_avail)
                        [~, solidity_no]    = min(abs(solidity-solidities_avail));
%                         warning(['Set solidity of ' num2str(solidity,3) ' is not available. Solidity for blade profile selection and stagger angle estimation changed to ' num2str(solidities_avail(solidity_no)) '.']);
                        solidity            = solidities_avail(solidity_no);
                    end
                    
                    %% Loop through airfoil data for given solidity, store possible points
                    found_points = [];
                    
%                     disp(['trying solidity ' num2str(solidity)])
                    for i=1:length(profile_data)
%                         disp(['Checking ' profile_data(i).name])
                        if profile_data(i).solidity == solidity;
%                             disp([profile_data(i).name ' has solidity ' num2str(solidity) ])
                            %% Check beta_in is within beta_1 range
                            if beta_in_deg >= min(profile_data(i).beta1range) && beta_in_deg <= max(profile_data(i).beta1range)
                                %% Interpolate beta_2 on first and last spline for given beta_in_deg
                                beta_out_max = ppval(profile_data(i).splines(1), beta_in_deg);
                                beta_out_min = ppval(profile_data(i).splines(length(profile_data(i).splines)), beta_in_deg);
                                %% Check beta_out_deg in this range
                                if beta_out_deg >= beta_out_min && beta_out_deg<= beta_out_max
%                                     disp(['For ' profile_data(i).name ' with solidity ' num2str(solidity) ', the blade outflow angle for the specified blade inflow angle lies within the specified range of Mellor.'])
                                    %% IF so, find beta_out for beta_in_deg for each alpha, and remove double entries
                                    outflowvsalpha=[];
                                    for j=1:length(profile_data(i).alphas)
                                        outflowvsalpha=[outflowvsalpha; ppval(profile_data(i).splines(j), beta_in_deg), profile_data(i).alphas(j)];
                                    end
                                    % Remove doubles?
                                    %% Interpolate to obtain actual alpha
                                    alpha_deg   = ppval(spline(outflowvsalpha(:,1), outflowvsalpha(:,2)),beta_out_deg);
                                    
%                                     disp(['Interpolation of the various angles of attack for the given inflow angle beta_in= ' num2str(beta_in_deg,3) 'deg yields an angle of attack of alpha = ' num2str(alpha_deg,3) 'deg corresponding to the specified outflow angle beta_out = ' num2str(beta_out_deg,3) 'deg.']);
                                    %% Check positive stall margin
                                    if beta_out_deg > ppval(profile_data(i).splines(length(profile_data(i).splines)), max(profile_data(i).beta1range)) % If design outflow angle is larger than the outflow angle for highest angle of attack and argest inflow angle...
                                        stall_mar_pos = max(profile_data(i).beta1range)-beta_in_deg; % Assume the stall margin as the angle between maximum and actual inflow angle
                                    else
                                        interval        = profile_data(i).beta1range;
                                        outcomes(1)     = ppval(profile_data(i).splines(length(profile_data(i).splines)), interval(1));
                                        outcomes(2)     = ppval(profile_data(i).splines(length(profile_data(i).splines)), interval(2));
                                        stall_mar_pos=[];
                                        while isempty(stall_mar_pos)
                                            beta_check      = mean(interval);
                                            beta_out_check  = ppval(profile_data(i).splines(length(profile_data(i).splines)), beta_check);
                                            if (beta_out_deg ~= 0 && abs((beta_out_check - beta_out_deg)/beta_out_deg)<0.05) || (beta_out_deg == 0 && abs(beta_out_check - beta_out_deg)<0.05)
                                                stall_mar_pos = beta_check - beta_in_deg;
                                            elseif (beta_out_check - beta_out_deg)>0
                                                interval(2) = beta_check;
                                                outcomes(2) = beta_out_check;
                                            elseif (beta_out_check - beta_out_deg)<0
                                                interval(1) = beta_check;
                                                outcomes(1) = beta_out_check;
                                            end
                                        end
                                    end
                                    
                                    %% Check negative stall margin
                                    if beta_out_deg < ppval(profile_data(i).splines(1), min(profile_data(i).beta1range)) % If design outflow angle is larger than the outflow angle for highest angle of attack and argest inflow angle...
                                        stall_mar_neg = beta_in_deg - min(profile_data(i).beta1range); % Assume the stall margin as the angle between maximum and actual inflow angle
                                    else
                                        interval        = profile_data(i).beta1range;
                                        outcomes(1)     = ppval(profile_data(i).splines(1), interval(1));
                                        outcomes(2)     = ppval(profile_data(i).splines(1), interval(2));
                                        stall_mar_neg=[];
                                        while isempty(stall_mar_neg)
                                            beta_check      = mean(interval);
                                            beta_out_check  = ppval(profile_data(i).splines(1), beta_check);
                                            if (beta_out_deg ~= 0 && abs((beta_out_check - beta_out_deg)/beta_out_deg)<0.05) || (beta_out_deg == 0 && abs(beta_out_check - beta_out_deg)<0.05)
                                                stall_mar_neg = beta_in_deg - beta_check;
                                            elseif (beta_out_check - beta_out_deg)>0
                                                interval(2) = beta_check;
                                                outcomes(2) = beta_out_check;
                                            elseif (beta_out_check - beta_out_deg)<0
                                                interval(1) = beta_check;
                                                outcomes(1) = beta_out_check;
                                            end
                                        end
                                    end
                                    
                                    %% Write to found_points
                                    found_points = [found_points; alpha_deg, stall_mar_pos, stall_mar_neg];
%                                     disp(['Further inpection of the appropriate graph yields stall margins of  Delta beta_in = ' num2str(stall_mar_pos,3) 'deg and Delta beta_in = -' num2str(stall_mar_neg,3) 'deg. \r\n']);
                                end
                            end
                        end
                    end
                    %% If no points found: extend search to other solidities
                    tried_solidities=[];
                    stagger_angle=[];
                    while isempty(found_points)
                        tried_solidities = [tried_solidities, solidity];
                        solidity = [];
                        if length(unique(tried_solidities, 'sorted')) == length(unique(solidities_avail, 'sorted')) && prod(unique(tried_solidities, 'sorted')==unique(solidities_avail, 'sorted'))
                            stagger_angle_deg   = 30;                           % [deg] Default stagger angle value
                            stagger_angle       = deg2rad(stagger_angle_deg);   % [rad] Default stagger angle value
                            %warning(['No suitable profile found for ' obj.name '. Defaulting to stagger angle $\\gamma = ' num2str(stagger_angle_deg,3) '^\\circ$. ']);
                            break
                        else
                            for i=1:length(solidities_avail)
                                if ~ismember(solidities_avail(i),tried_solidities) && (isempty(solidity) || abs(solidities_avail(i)-solidity_orig)<abs(solidity-solidity_orig))
                                    solidity = solidities_avail(i);
                                end
                            end
                        end
%                         disp(['trying solidity ' num2str(solidity)])
                        for i=1:length(profile_data)
                            if profile_data(i).solidity == solidity;
                                %% Check beta_in is within beta_1 range
                                if beta_in_deg >= min(profile_data(i).beta1range) && beta_in_deg <= max(profile_data(i).beta1range)
                                    %% Interpolate beta_2 on first and last spline for given beta_in_deg
                                    beta_out_max = ppval(profile_data(i).splines(1), beta_in_deg);
                                    beta_out_min = ppval(profile_data(i).splines(length(profile_data(i).splines)), beta_in_deg);
                                    %% Check beta_out_deg in this range
                                    if beta_out_deg >= beta_out_min && beta_out_deg<= beta_out_max
                                        %% IF so, find beta_out for beta_in_deg for each alpha, and remove double entries
                                        outflowvsalpha=[];
                                        for j=1:length(profile_data(i).alphas)
                                            outflowvsalpha=[outflowvsalpha; ppval(profile_data(i).splines(j), beta_in_deg), profile_data(i).alphas(j)];
                                        end
                                        % Remove doubles?
                                        %% Interpolate to obtain actual alpha
                                        alpha_deg   = ppval(spline(outflowvsalpha(:,1), outflowvsalpha(:,2)),beta_out_deg); 

                                        %% Check positive stall margin
                                        if beta_out_deg > ppval(profile_data(i).splines(length(profile_data(i).splines)), max(profile_data(i).beta1range)) % If design outflow angle is larger than the outflow angle for highest angle of attack and argest inflow angle...
                                            stall_mar_pos = max(profile_data(i).beta1range)-beta_in_deg; % Assume the stall margin as the angle between maximum and actual inflow angle
                                        else
                                            interval        = profile_data(i).beta1range;
                                            outcomes(1)     = ppval(profile_data(i).splines(length(profile_data(i).splines)), interval(1));
                                            outcomes(2)     = ppval(profile_data(i).splines(length(profile_data(i).splines)), interval(2));
                                            stall_mar_pos=[];
                                            while isempty(stall_mar_pos)
                                                beta_check      = mean(interval);
                                                beta_out_check  = ppval(profile_data(i).splines(length(profile_data(i).splines)), beta_check);
                                                if (beta_out_deg ~= 0 && abs((beta_out_check - beta_out_deg)/beta_out_deg)<0.05) || (beta_out_deg == 0 && abs(beta_out_check - beta_out_deg)<0.05)
                                                    stall_mar_pos = beta_check - beta_in_deg;
                                                elseif (beta_out_check - beta_out_deg)>0
                                                    interval(2) = beta_check;
                                                    outcomes(2) = beta_out_check;
                                                elseif (beta_out_check - beta_out_deg)<0
                                                    interval(1) = beta_check;
                                                    outcomes(1) = beta_out_check;
                                                end
                                            end
                                        end

                                        %% Check negative stall margin
                                        if beta_out_deg < ppval(profile_data(i).splines(1), min(profile_data(i).beta1range)) % If design outflow angle is larger than the outflow angle for highest angle of attack and argest inflow angle...
                                            stall_mar_neg = beta_in_deg - min(profile_data(i).beta1range); % Assume the stall margin as the angle between maximum and actual inflow angle
                                        else
                                            interval        = profile_data(i).beta1range;
                                            outcomes(1)     = ppval(profile_data(i).splines(1), interval(1));
                                            outcomes(2)     = ppval(profile_data(i).splines(1), interval(2));
                                            stall_mar_neg=[];
                                            while isempty(stall_mar_neg)
                                                beta_check      = mean(interval);
                                                beta_out_check  = ppval(profile_data(i).splines(1), beta_check);
                                                if (beta_out_deg ~= 0 && abs((beta_out_check - beta_out_deg)/beta_out_deg)<0.05) || (beta_out_deg == 0 && abs(beta_out_check - beta_out_deg)<0.05)
                                                    stall_mar_neg = beta_in_deg - beta_check;
                                                elseif (beta_out_check - beta_out_deg)>0
                                                    interval(2) = beta_check;
                                                    outcomes(2) = beta_out_check;
                                                elseif (beta_out_check - beta_out_deg)<0
                                                    interval(1) = beta_check;
                                                    outcomes(1) = beta_out_check;
                                                end
                                            end
                                        end

                                        %% Write to found_points
                                        found_points = [found_points; alpha_deg, stall_mar_pos, stall_mar_neg];
                                    end
                                end
                            end
                        end
                        
                    end
                    
                    if isempty(stagger_angle)
                        %% Check "stall margin" for found data-points, select profile with highest mean (of positive and negative) stall margin
                        msm =[];
                        angle_of_attack=[];
                        for i=1:size(found_points,1)
                            mean_stall_margin = mean([found_points(i,2), found_points(i,3)]);
                            if isempty(msm) || mean_stall_margin>msm
                                angle_of_attack = found_points(i,1);
                            end
                        end



                        %% Find stagger angle, axial chord, blade length
                        stagger_angle   = beta_in - deg2rad(angle_of_attack);           % [rad] Stagger angle  
                        chord_axial     = obj.chord * cos(stagger_angle);               % [m] Axial chord length
                        obj.length      = chord_axial * (1 +obj.chordclearance);        % [m] Blade + clearance axial length

                    else
                        chord_axial     = obj.chord * cos(stagger_angle);               % [m] Axial chord length
                        obj.length      = chord_axial * (1 +obj.chordclearance);        % [m] Blade + clearance axial length

                    end
                    
                    
                    
            end
            
            obj.diameter_i  = 2*r_mean - bladeheight;
            obj.diameter_o  = 2*r_mean + bladeheight;
            
            
            %% Estimate blade mass
            obj.AR      = bladeheight / obj.chord;
            obj.vol     = bladeheight * obj.chord^2 * tc_mean;
            if obj.cooled == true
                obj.vol = 0.8 * obj.vol;    % Factor to account for blade cooling passages OnatKlees1979 p 27
            end
            obj=getdensity(obj);
            obj.mass=obj.vol*obj.density;
        end
        
        function solidity = aerocalc_turb_Farokhi(obj, bladeheight, r_mean, Re_given, nu_throat, M_throat, gamma_throat, V_rel_out, beta_in, beta_out, zweifel_coeff)
            %% Calculates turbine blade properties insprired by the method of Farokhi (2014)
            
            if beta_in < 0 %|| (beta_in == 0 && beta_out <0)
                beta_in = -beta_in;
                beta_out = -beta_out;
            end
            

             
            %% Calculate solidity
            obj.h_blade     = bladeheight;
            %% Calculate optimal and actual solidities through Zweifel coefficient
            solidity_opt    = (2/zweifel_coeff)*(cos(beta_out)/cos(beta_in))*sin(abs(beta_in - beta_out));   % [-] Calculate optimal solidity (Source: Farokhi Eq. 10.52, modified due to inconsistencies in his example calculation)
            V_rel_avg       = mean([tan(beta_in), tan(beta_out)]);                                      % [-] Average (normalised) relative velocity
            gamma_0         = atan2(V_rel_avg,1);                                                       % [rad] Stagger angle approximation (Farokhi Eq. 10.94)
            solidity        = solidity_opt/cos(gamma_0);                                                % [-] Correct for stagger angle (Source: Farokhi Eq. 10.94???) Seems more like p. 748

            
            %% Determine throat opening dimension
            throat_dim  = Re_given * nu_throat/V_rel_out;

            
            %% Determine blade spacing
            if M_throat <1
                blade_spacing   = throat_dim / cos(beta_out);           % [m] Source: Farokhi Eq. 10.95

            else
                A_rat           = (1/M_throat)*((1+(gamma_throat - 1)/2 * M_throat^2)/((gamma_throat + 1)/2))^((gamma_throat + 1)/(2*(gamma_throat-1)));  % [-] Sonic throat area ratio (Farokhi eq. 2.94)
                blade_spacing   = throat_dim * A_rat / cos(beta_out);   % [m] Source: Farokhi Eq. 10.96
            end
            
            
            %% Determine mean chord c_m
            obj.chord     = solidity * blade_spacing; % [m] Chord length estimation
            
            
            
            if ~isempty(imag(obj.chord)) && imag(obj.chord)~=0
                error(['Complex chord length found of ' num2str(obj.chord,3) 'm.']);
            end
            
%             %% Find blade leading, trailing and camber line angles (See Farokhi pg 736)
%             induced_turning = deg2rad(14*(1-beta_in/70) + 9*(1.8 - solidity));  % [rad] Farokhi Eq. 10.89
%             beta_in_act     = beta_in + induced_turning;                        % [rad] Farokhi Eq. 10.91
%             LE_angle        = beta_in - incidence_angle; 
%             TE_angle        = beta_out - deviation_angle;
%             camber_angle    = LE_angle - TE_angle;
% 
%             %% Determine stagger angle, axial chord
%             stagger_angle   = beta_in - incidence_angle - 0.5*camber_angle; % [rad] Blade stagger angle
%             chord_axial     = obj.chord * cos(stagger_angle);               % [m] Axial chord length
%             obj.length      = chord_axial * (1 +obj.chordclearance);        % [m] Blade + clearance axial length
            
            
            %% Determine stage length
            stagger_angle = gamma_0; % TEMPORARY WORKAROUND!!!
            chord_axial     = obj.chord * cos(stagger_angle);               % [m] Axial chord length
            obj.length      = chord_axial * (1 +obj.chordclearance);        % [m] Blade + clearance axial length
            
%             %% Determine t/c-ratio
%             tc_mean = 0.5; % TEMPORARY WORKAROUND!!!!
            
            %% Calculate diameters
            obj.diameter_i  = 2*r_mean - bladeheight;
            obj.diameter_o  = 2*r_mean + bladeheight;
            
            %% Check whether K-factor is known
            if isempty(obj.K)
                obj.K   = 0.195;
            end
            
            %% Estimate blade mass
            obj.AR      = bladeheight / obj.chord;
%             obj.vol     = bladeheight * obj.chord^2 * tc_mean;
            obj.vol = obj.K*obj.h_blade^3 / (obj.AR^2);
            if obj.cooled == true
                obj.vol = 0.8 * obj.vol;    % Factor to account for blade cooling passages OnatKlees1979 p 27
            end
            obj=getdensity(obj);
            obj.mass=obj.vol*obj.density;
        end
        
        function mymass = getmass(obj)
            %% Check whether K-factor is known
            if isempty(obj.K)
                obj.K   = 0.120;
            end
            
            %% Find blade height and volume
            if isempty(obj.h_blade)
                obj.h_blade = (obj.diameter_o - obj.diameter_i)/2;
            end
            
            obj.vol = obj.K*obj.h_blade^3 / (obj.AR^2);
%             vol_orig = obj.vol;
            if obj.cooled == true
                obj.vol = 0.8 * obj.vol;    % Factor to account for blade cooling passages OnatKlees1979 p 27
            end
            

            
            %% Calculate blade dimensions
            if isempty(obj.chord)
                obj.chord = obj.h_blade / obj.AR;
            end
            if isempty(obj.length)
                obj.length = obj.chord *(1+obj.chordclearance); %length including chord clearance
            end
            obj=getdensity(obj);
            obj.mass=obj.vol*obj.density;
            mymass = obj.mass;
        end
    end
end

classdef Disk < Component
    %% Models compressor and turbine rotor discs
    %% N.B. Needs to incorporate stage rotor length as maximum disc thickness
    properties
        Shaft;
        type;
        RPM;
        sigma_bp;
        calc_used='WATE1977';   % Sets used calculation procedure, options 'WATE1977' (chart-based) or 'OnatKlees1979' (trapezoidal disc approximation)
%         calc_used='OnatKlees1979';   % Sets used calculation procedure, options 'WATE1977' (chart-based) or 'OnatKlees1979' (trapezoidal disc approximation)
        d_shaft;                % [m] Outer diameter of corresponding shaft
        c_ax_blade;             % [m] Axial chord of mounted blades
    end
    
    methods
        function obj = Disk(name, Shaft, type, RPM, sigma_bp, diameter, material)
            %% Load inputs
            obj@Component(name);
            obj.Shaft=Shaft;
            obj.type=type;
            obj.RPM=RPM;
            obj.sigma_bp=sigma_bp;
            obj.diameter=diameter;
            obj.material=material;
            
            
        end
        
        function mymass = getmass(obj)            
            switch obj.calc_used
                case 'WATE1977'
                    %% N.B. Currently uses WATE method as describe by Onat & Klees (1979) and Pera et al.(1977)

        %             %% Set boundary conditions
        %             t_min = 0.001; % minimal disc thickness 1mm (arbitrary value)
        %             t_max = 0.05; % maximal disc thickness 5cm (should be set to stage length)

                    %% Convert input units
                    sigma_bp_lb_in = obj.sigma_bp / (convlength(1,'m','in'))^2 * convmass(1,'kg','lbm')/obj.g;

        %             t_min_in = convlength(t_min, 'm', 'in');
        %             t_max_in = convlength(t_max, 'm', 'in');
                    diameter_in = convlength(obj.diameter, 'm', 'in');

                    getdensity(obj);
                    sigma_yield_lb_in = obj.sigma_yield / (convlength(1,'m','in'))^2 * convmass(1,'kg','lbm')/obj.g;


                    %% Set up interpolation matrix based on type
                    switch obj.type
                        case 'compFan'
                            %% Set up interpolation matrices based on Pera et al figure 9
                            fig9datapoints=[2.559, 2.872, 3.217, 3.573, 3.983, 4.361, 4.728, 5.052, 5.246;...
                                            1.207, 1.236, 1.274, 1.312, 1.354, 1.393, 1.426, 1.459, 1.478];
                            fig9datapoints(1,:)=fig9datapoints(1,:)*10^5;
        %                     %% Optimise t for minimum volume
        %                     [t_in, vol_in] = fminbnd(@(t)(interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * t), 'pchip') * diameter_in^2), t_min_in, t_max_in);
                            %% Calculate disc volume
                            vol_in  = interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * (0.5 * diameter_in)), 'pchip') * diameter_in^2;
                            t_in    = vol_in / (0.25 * pi() * diameter_in^2);

                        case 'compSteel'
                            %% Set up interpolation matrices based on Pera et al figure 9
                            fig9datapoints = [-0.016, 0.364, 0.809, 1.209, 1.738, 2.265, 2.726, 3.272, 3.806, 4.318, 4.905, 5.417, 5.908, 6.293, 6.783, 7.519, 8.170;...
                                               0.117, 0.120, 0.123, 0.139, 0.192, 0.279, 0.376, 0.512, 0.662, 0.812, 0.984, 1.143, 1.284, 1.393, 1.542, 1.769, 1.964];
                            fig9datapoints(1,:)=fig9datapoints(1,:)*10^5;
        %                     %% Optimise t for minimum volume
        %                     [t_in, vol_in] = fminbnd(@(t)(interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * t), 'pchip') * diameter_in^2), t_min_in, t_max_in);
                            %% Calculate disc volume
                            vol_in  = interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * (0.5 * diameter_in)), 'pchip') * diameter_in^2;
                            t_in    = vol_in / (0.25 * pi() * diameter_in^2);


                        case 'compTi'
                            %% Set up interpolation matrices based on Pera et al figure 9
                            fig9datapoints = [-0.005, 0.288, 0.635, 1.023, 1.356, 1.709, 2.039, 2.370, 2.732, 3.105, 3.489, 3.862, 4.235, 4.608, 4.970, 5.365, 5.727, 6.079, 6.516, 6.953, 7.336, 7.709, 8.114;...
                                               0.117, 0.119, 0.122, 0.164, 0.233, 0.324, 0.424, 0.533, 0.650, 0.768, 0.895, 1.013, 1.130, 1.248, 1.366, 1.493, 1.606, 1.723, 1.859, 2,     2.126, 2.249, 2.380];
                            fig9datapoints(1,:)=fig9datapoints(1,:)*10^5;
        %                     %% Optimise t for minimum volume
        %                     [t_in, vol_in] = fminbnd(@(t)(interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * t), 'pchip') * diameter_in^2), t_min_in, t_max_in);
                            %% Calculate disc volume
                            vol_in  = interp1(fig9datapoints(1,:), fig9datapoints(2,:), (sigma_bp_lb_in * (0.5 * diameter_in)), 'pchip') * diameter_in^2;
                            t_in    = vol_in / (0.25 * pi() * diameter_in^2);


                        case 'turb'
                            %% Set up interpolation matrices based on Pera et al figure 11
                             fig11datapoints = [0.000, 0.020, 0.040, 0.061, 0.085, 0.111, 0.135, 0.158, 0.173, 0.190, 0.204, 0.218, 0.231, 0.246, 0.258, 0.273, 0.285, 0.297, 0.307, 0.318, 0.333, 0.346, 0.357, 0.368, 0.379, 0.390, 0.405;...
                                                0.000, 0.017, 0.037, 0.060, 0.079, 0.104, 0.126, 0.145, 0.169, 0.209, 0.258, 0.316, 0.377, 0.455, 0.524, 0.616, 0.696, 0.780, 0.861, 0.939, 1.048, 1.143, 1.224, 1.305, 1.383, 1.470, 1.576];


                            %% Calculate disc volume
                            vol_in  = interp1(fig11datapoints(1,:), fig11datapoints(2,:), (sigma_bp_lb_in * (0.5 * diameter_in)/sigma_yield_lb_in), 'linear', 'extrap') * diameter_in^2; % Linearly extrapolated due to unlikely behaviour for data-points outside original range
        %                     vol_in  = interp1(fig11datapoints(1,:),
        %                     fig11datapoints(2,:), (sigma_bp_lb_in * (0.5 *
        %                     diameter_in)/sigma_yield_lb_in), 'pchip') *
        %                     diameter_in^2; % Does not work: yields extreme
        %                     negative value
                            t_in    = vol_in / (0.25 * pi() * diameter_in^2);

                    end



                    %% Convert output values to SI
                    t = convlength(t_in,'in', 'm');
                    vol = vol_in * convlength(1, 'in', 'm')^3;
                    obj.mass = vol * obj.density;


                    %% Write to output
                    obj.length = t;
                    mymass = obj.mass;
                    
                case 'OnatKlees1979'
                    %% Uses the trapeziodal disc computation described in Onat, Klees (1979) section 1.2.3
                    
                    %% Ensure material properties are set
                    getdensity(obj);

                    
                    %% Find radii
                    r_h     = obj.diameter/2;   % [m] Disc rim radius
                    r_o     = 0.9 * r_h;        % [m] Disc trapezoidal section outer radius
                    if (r_h - r_o) < convlength(0.75,'in','m') && (r_h - convlength(0.75,'in','m'))>0 
                        r_o = r_h - convlength(0.75,'in','m');    % Disc rim minimum thickness assumed to be at least 3/4" (Onat, Klees, 1979, section 1.2.3)
                    end
                    if ~isempty(obj.d_shaft) && obj.d_shaft > 0
                        r_i = obj.d_shaft/2;    % [m] Disc inner radius assumed to be equal to the shaft outer radius
                    else
                        r_i = 0.1*r_h;          % [m] If no shaft outer radius is known, assume a disc r_h/r_i ratio of 10
                    end
                    if r_i > r_o
                        r_i = 0.8 * r_o;        % [m] If the inner radius exceeds the outer radius, set the inner radius to 80% of the outer radius
                    end
                    
                    %% Assume rim thickness equal to rotor blade axial chord
                    if ~isempty(obj.c_ax_blade)
                        t_rim   = obj.c_ax_blade;               % [m]
                    else
                        t_rim   = r_h - r_o;                    % [m] If no axial blade chord was found, assume equal to rim thickness
                    end
                    r_cog_rim   = mean([r_h, r_o]);             % [m] 
                    V_rim       = 2*pi()*r_cog_rim*(r_h-r_o);   % [m^3] Assume constant thickness rim
                    m_rim       = V_rim * obj.density;          % [kg]
                    
                    %% Calculate outer trapezoidal required thickness for 75% ultimate material strength
                    sigma_allow_o   = 0.75 * obj.sigma_ult;
                    t_o             = (obj.sigma_bp * r_h * t_rim + m_rim * r_cog_rim * 2 * pi() * (obj.RPM/60)^2)/(r_o * sigma_allow_o);
                    
                    %% Calculate inner trapezoidal required thickness for 50% ultimate material strength
                    sigma_allow_i   = 0.5 * obj.sigma_ult;
                    r_cog_trap      = @(t_i) (t_o * (r_o + r_i) +(t_i - t_o)*(r_o + 2 * r_i)/3)/(t_i + t_o);
                    V_trap          = @(t_i) 2*pi()*((t_i/2)*(r_o^2 - r_i^2) + ((r_o^3 - r_i^3)/3 - r_i * (r_o^2 - r_i^2)/2)*((t_o - t_i)/(r_o - r_i)));
                    m_trap          = @(t_i) V_trap(t_i) * obj.density;
                    delta_sigma_i   = @(t_i) (((obj.sigma_bp * r_h * t_rim) + (m_rim * r_cog_rim * 2 * pi() * (obj.RPM/60)^2) + (m_trap(t_i) * r_cog_trap(t_i) * 2 * pi() * (obj.RPM/60)^2) )/(r_i * t_i)) - sigma_allow_i;
                    t_i             = fzero(delta_sigma_i, [0.1*t_rim, 2.5*t_rim]);
                    
                    %% Collect masses and dimensions
                    obj.mass    = m_rim + m_trap(t_i);  % [kg]
                    obj.length  = max([t_rim, t_o, t_i]);   % [m]
                    
                    mymass = obj.mass;
            end
            

            
            
        end
            
        function obj = updateRPM(obj, RPM)
            obj.RPM         = RPM;
        end
        
        function obj = updateBladePull(obj, sigma_bp)
            obj.sigma_bp    = sigma_bp;
        end
        
        function obj = updateCax(obj, c_ax)
            obj.c_ax_blade  = c_ax;
        end
        
        function obj = updateDshaft(obj, d_shaft)
            obj.d_shaft     = d_shaft;
        end
    end
    
end
    
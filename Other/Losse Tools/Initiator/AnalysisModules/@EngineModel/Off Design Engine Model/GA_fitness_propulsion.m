% -------------------------------------------------------------------------
% GA_fitness_propulsion(ch, WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type)
% purpose:  calculates fitness value (fuel weigth)
% requires: DSGN_propulsion_classic / DSGN_propulsion_bli
%           DSGN_performance_model
%           fair
%           rgcompr
%           get_ISAdata
% inputs:   ch (chromosome)
%           WT (weight structure)
%           aircraft (structure containing aircraft data)
%           psystem (structure containing propulsion system data)
%           constraints (structure containing constraints data)
%           input_range (Nx2 array containing input range of chromosome)
%           chromosome_length
%           propulsion_type (string that defines propulsion type)
% outputs:  fitness
%           PROPDATA
% 
% author:  Erwin Kok
% -------------------------------------------------------------------------
%%
%

function [fitness, PROPDATA] = GA_fitness_propulsion(ch, WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type)

%initialize fitness, iteration, thrust_exit_flag and PROPDATA
fitness = 0;
iteration = 0;
thrust_exit_flag = [];
load empty_PROPDATA;

%initialize thrust/drag tolerance
tolerance = [100 100000];       %tolerance: 0.1 N thrust difference and 100 km range difference

switch propulsion_type
    case 'classic'
        %load definition_data_classic
        definition_data_classic;
        
        %set speed of sound and density at cruise
        a_cr = get_ISAdata(FCONDATA.altitude, 0, 'speedofsound');
        rho_cr = get_ISAdata(FCONDATA.altitude, 0, 'density');
        
        %set MODELDATA according to lth chromosome
        MODELDATA.bypass_ratio = ch(1);
        MODELDATA.pi.fan = ch(2);
        MODELDATA.pi.lpc = ch(2);
        MODELDATA.pi.ipc = sqrt(ch(3)/MODELDATA.pi.fan);
        MODELDATA.pi.hpc = sqrt(ch(3)/MODELDATA.pi.fan);
        MODELDATA.T04 = ch(4);
        MODELDATA.Ws0 = 500;   %mass flow 
        WT.fuel = 800000;
        
        try
        while isempty(thrust_exit_flag)
            %evaluate design point performance
            [PROPDATA] = DSGN_propulsion_classic(psystem.Tmetal_limit, psystem.pi_intake, psystem.D_W0, MODELDATA, FCONDATA);

            %evaluate gas turbine weight
            [WT.gasturbine] = DSGN_weight_model(ch(1), ch(3), PROPDATA.Wstd.s0, PROPDATA.Wstd.s21, 1800, 2010);
            WT.nacelle = 1.45*9.81*PROPDATA.Wstd.s0*psystem.beta_weight_nacelle;

            %evaluate aircraft take-off weight
            WT.takeoff = psystem.number_of_engines*(WT.gasturbine+WT.nacelle) + WT.fuel + (WT.empty-psystem.WT_ref_propsystem) + WT.payload;     %[N] take-off weight

            %evaluate cruise drag
            Cl = WT.takeoff/(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*aircraft.S_ref);                  %[-]
            Cd = aircraft.Cd0_cr + aircraft.K1_cr*Cl^2 + aircraft.Cdw_cr + aircraft.Cdt_cr;      %[-]
            D_cr = Cd*(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*aircraft.S_ref);                        %[N]

            %evaluate cruise mission constraints (Brequet range equation)
            cruise_range = (FCONDATA.mach*a_cr)*(WT.takeoff)/(D_cr*PROPDATA.SFC)*log(WT.takeoff/(WT.takeoff-WT.fuel));    %[m]

            %evaluate error
            error = [abs(psystem.number_of_engines*PROPDATA.Tnet - D_cr) abs(cruise_range - constraints.design_range)];
            iteration = iteration + 1;

            if sum(error < tolerance)~=2   %when this is 2 both errors are within tolerances
                %change massflow and fuel weight
                MODELDATA.Ws0 = D_cr/(psystem.number_of_engines*PROPDATA.Tnet)*MODELDATA.Ws0;
                WT.fuel = constraints.design_range/cruise_range*WT.fuel;
            else
                thrust_exit_flag = 1;
            end
        end %while loop

        %evaluate penalty functions
        g = [];

        %check input ranges
        for u=1:chromosome_length
            g_lower = max([0 -ch(u)+input_range(u,1)]);
            g_upper = max([0 ch(u)-input_range(u,2)]);
            g = [g; g_lower; g_upper];
        end

        %additional constraints
        g(chromosome_length*2+1) = max([0 -PROPDATA.POINTDATA.blade_height*1000+constraints.min_hbl]);   %minimal h_bl for high pressure compressor
        g(chromosome_length*2+2) = max([0 -PROPDATA.POINTDATA.pi.hpt+constraints.min_hptpr])*100;        %minimal hptpr (*100 for scaling)
        g(chromosome_length*2+3) = max([0 -PROPDATA.POINTDATA.pi.ipt+constraints.min_iptpr])*100;        %minimal iptpr (*100 for scaling)
        g(chromosome_length*2+4) = max([0 PROPDATA.POINTDATA.Tt.s3-constraints.max_t3]);                 %maximal hpc exit temperature in cruise
        g(chromosome_length*2+5) = max([0 PROPDATA.POINTDATA.Tt.s48-constraints.max_t48]);               %maximal lpt inlet temperature in cruise

        penalty = sum(g.^2);
        constraints_active = (g-0.01*g) > 0;       %if g larger than zero (with 1%tolerance) then constraint is active

        %evaluate fitness value
        fitness = WT.takeoff + penalty*1000000;      %scale penalty to have effect on relative large WT.takeoff

        %write additional data to PROPDATA
        PROPDATA.WT = WT;
        PROPDATA.blade_height = PROPDATA.POINTDATA.blade_height;
        PROPDATA.Tt3 = PROPDATA.POINTDATA.Tt.s3;
        PROPDATA.Tt48 = PROPDATA.POINTDATA.Tt.s48;

        catch
            fitness = 1e14;
        end
        
    case 'bli'
        %load definition_data_bli
        definition_data_bli;
        
        %set speed of sound and density at cruise
        a_cr = get_ISAdata(FCONDATA.altitude, 0, 'speedofsound');
        rho_cr = get_ISAdata(FCONDATA.altitude, 0, 'density');
        
        % Create freestream pressure recovery data for FCONDATA.mach/altitude
        %get atmosphere data
        gamma = get_ISAdata(FCONDATA.altitude, 0, 'gamma');
        T0 = get_ISAdata(FCONDATA.altitude, 0, 'temperature');
        R = get_ISAdata(FCONDATA.altitude, 0, 'gasconstant');
        Pti_Pt0 = 0.7:0.01:1;     %range of calculated freestream pressure recoveries

        % Calculate intake mach number
        Pt0_P0 = (1 + (gamma-1)/2*FCONDATA.mach^2)^(gamma/(gamma-1));
        Pti_Pi = Pti_Pt0.*Pt0_P0;
        Mi = sqrt(2/(gamma-1).*(Pti_Pi.^((gamma-1)/gamma)-1));

        % Calculate intake velocity
        Tt0 = T0*(1 +(gamma-1)/2*FCONDATA.mach^2);
        Ti = Tt0./(1 +(gamma-1)/2.*Mi.^2);
        ai = sqrt(gamma*R.*Ti);
        Vi_range = Mi.*ai;        
        
        %set MODELDATA according to lth chromosome
        MODELDATA.bypass_ratio = ch(1);
        MODELDATA.pi.fan = ch(2);
        MODELDATA.pi.lpc = ch(2);
        MODELDATA.pi.ipc = sqrt(ch(3)/MODELDATA.pi.fan);
        MODELDATA.pi.hpc = sqrt(ch(3)/MODELDATA.pi.fan);
        MODELDATA.T04 = ch(4);
        MODELDATA.Ws0 = 150;   %mass flow 
        WT.fuel = 1400000; 
        
        try
        while isempty(thrust_exit_flag)
            %evaluate design point performance
        [PROPDATA] = DSGN_propulsion_bli(psystem.Ding_T, psystem.Tmetal_limit, psystem.pi_intake, psystem.D_W0, Pti_Pt0, Vi_range, MODELDATA, FCONDATA);

            %evaluate gas turbine weight
            [WT.gasturbine] = DSGN_weight_model(ch(1), ch(3), PROPDATA.Wstd.s0, PROPDATA.Wstd.s21, 1800, 2010);
            WT.nacelle = 1.45*9.81*PROPDATA.Wstd.s0*psystem.beta_weight_nacelle;

            %evaluate aircraft take-off weight
            WT.takeoff = psystem.number_of_engines*(WT.gasturbine+WT.nacelle) + WT.fuel + (WT.empty-psystem.WT_ref_propsystem) + WT.payload;     %[N] take-off weight

            %evaluate cruise drag
            Cl = WT.takeoff/(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*aircraft.S_ref);                  %[-]
            Cd = aircraft.Cd0_cr + aircraft.K1_cr*Cl^2 + aircraft.Cdw_cr + aircraft.Cdt_cr;      %[-]
            D_cr = Cd*(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*aircraft.S_ref);                        %[N]

            %evaluate cruise mission constraints (Brequet range equation)
            cruise_range = (FCONDATA.mach*a_cr)*(WT.takeoff)/(D_cr*PROPDATA.SFC)*log(WT.takeoff/(WT.takeoff-WT.fuel));    %[m]

            %evaluate error
            error = [abs(psystem.number_of_engines*PROPDATA.Tnet - D_cr) abs(cruise_range - constraints.design_range)];
            iteration = iteration + 1;

            if sum(error < tolerance)~=2   %when this is 2 both errors are within tolerances
                %change massflow and fuel weight
                MODELDATA.Ws0 = D_cr/(psystem.number_of_engines*PROPDATA.Tnet)*MODELDATA.Ws0;
                WT.fuel = constraints.design_range/cruise_range*WT.fuel;
            else
                thrust_exit_flag = 1;
            end
        end %while loop

        %evaluate penalty functions
        g = [];

        %check input ranges
        for u=1:chromosome_length
            g_lower = max([0 -ch(u)+input_range(u,1)]);
            g_upper = max([0 ch(u)-input_range(u,2)]);
            g = [g; g_lower; g_upper];
        end

        %additional constraints
        g(chromosome_length*2+1) = max([0 -PROPDATA.POINTDATA.blade_height*1000+constraints.min_hbl]);   %minimal h_bl for high pressure compressor
        g(chromosome_length*2+2) = max([0 -PROPDATA.POINTDATA.pi.hpt+constraints.min_hptpr])*100;        %minimal hptpr (*100 for scaling)
        g(chromosome_length*2+3) = max([0 -PROPDATA.POINTDATA.pi.ipt+constraints.min_iptpr])*100;        %minimal iptpr (*100 for scaling)
        g(chromosome_length*2+4) = max([0 PROPDATA.POINTDATA.Tt.s3-constraints.max_t3]);                 %maximal hpc exit temperature in cruise
        g(chromosome_length*2+5) = max([0 PROPDATA.POINTDATA.Tt.s48-constraints.max_t48]);               %maximal lpt inlet temperature in cruise

        penalty = sum(g.^2);
        constraints_active = (g-0.01*g) > 0;       %if g larger than zero (with 1%tolerance) then constraint is active

        %evaluate fitness value
        fitness = WT.takeoff + penalty*1000000;      %scale penalty to have effect on relative large WT.takeoff

        %write additional data to PROPDATA
        PROPDATA.WT = WT;
        PROPDATA.blade_height = PROPDATA.POINTDATA.blade_height;
        PROPDATA.Tt3 = PROPDATA.POINTDATA.Tt.s3;
        PROPDATA.Tt48 = PROPDATA.POINTDATA.Tt.s48;

        catch
            fitness = 1e14;
        end        
end
end

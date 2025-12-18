global GASDATA;

%clc;
%clear all;

%% Load Thermodynamic data (GASDATA), Turbofan model data (MODELDATA) and Flight condition data (FCONDATA)
definition_data_bli;

%% Set data
%set propulsion system parameters
Ding_T = 0.15;              %[-]    amount of ingested drag
Tmetal_limit = 1030;        %[K]    maximum metal temperature
pi_intake_sduct = 0.97;     %[-]    total pressure loss in intake and duct
D_W0 = 0.3*2.5;             %[N/kg] installation drag = 2.5N per kg mass flow
beta_weight_nacelle = 0.5;  %[-]    weigth reduction nacelle
number_of_engines = 8;      %[-]    number of engines
WT_refaircraft = 3*5000*9.81;         %[N]    weight of reference propulsion system

%set aircraft parameters
Cd0_cr = 0.0080;               %[-]    cruise parasite drag coeffient (Cd = Cd0 + Cdw + K1*Cl^2 + Cdt)
K1_cr = 0.0510;                %[-]    cruise induced drag factor
Cdt_cr = 0;                    %[-]    cruise trim drag coefficient 
Cdw_cr = 0.0020;               %[-]    cruise wave drag coefficient
S_ref = 1335.4;             %[m^2]  reference area
WT.empty = 133125*9.81;     %[N] aircraft empty weight (without engines)
WT.payload = 113000*9.81;   %[N] normal payload weight

%set design constraints
max_t3 = 850;       %[K]  maximal hpc exit temperature in cruise
max_t48 = 1100;     %[K]  maximal lpt inlet temperature in cruise
min_hbl = 11;       %[mm] minimal high pressure compressor blade height
min_hptpr = 0.25;   %[-]  minimal hpt pressure ratio (max 1:4)
min_iptpr = 0.25;   %[-]  minimal ipt pressure ratio (max 1:4)
design_range = 13000000; %[m] minimal range

%set flight condition data
a_cr = get_ISAdata(FCONDATA.altitude, 0, 'speedofsound');
rho_cr = get_ISAdata(FCONDATA.altitude, 0, 'density');

%set input_range for decision variables
input_range = [8 11; 1.5 1.8; 25 60; 1550 1700];        %BPR FPR LPC OPR IPHPSPLIT TET 
N = length(input_range);

%set size of population
population_size = 2*N+1;
epsilon = [0.01 0.01 0.1 1];
m=0;

%% Create freestream pressure recovery data for FCONDATA.mach/altitude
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


%% Start sensitivity

for l=1:population_size
    %start timer
    tic;
    
    %get new member of population
    %population(l,1:N) = rand(1,N).*(input_range(:,2)'-input_range(:,1)')+input_range(:,1)';
    population(l,1:N) = [9.93 1.67 53 1620];
    
    if l<N+1
        population(l,l) = population(l,l) + epsilon(l)/2;
    elseif l<2*N+1
        m=m+1;
        population(l,m) = population(l,m) - epsilon(m)/2;
    end
    
    %set MODELDATA according to lth chromosome
    MODELDATA.bypass_ratio = population(l,1);
    MODELDATA.pi.fan = population(l,2);
    MODELDATA.pi.lpc = population(l,2);
    MODELDATA.pi.ipc = sqrt(population(l,3)/MODELDATA.pi.fan);
    MODELDATA.pi.hpc = sqrt(population(l,3)/MODELDATA.pi.fan);
    MODELDATA.T04 = population(l,4);
    MODELDATA.Ws0 = 500;   %mass flow 
    WT.fuel = 800000;                       %fuel weight 

    %specify iteration parameters
    tolerance = [100 100000];       %tolerance: 0.1 N thrust difference and 100 km range difference
    thrust_exit_flag = [];
    iteration = 1;
    
    try
    while isempty(thrust_exit_flag)
        %evaluate design point performance
        [PROPDATA] = DSGN_bli_propulsion(Ding_T, Tmetal_limit, pi_intake_sduct, D_W0, Pti_Pt0, Vi_range, MODELDATA, FCONDATA);

        %evaluate gas turbine weight
        [WT.gasturbine] = DSGN_weight_model(population(l,1), population(l,3), PROPDATA.Wstd.s0, PROPDATA.Wstd.s21, 1800, 2010);
        WT.nacelle = 1.45*9.81*PROPDATA.Wstd.s0*beta_weight_nacelle;
                
        %evaluate aircraft take-off weight
        WT.takeoff = number_of_engines*(WT.gasturbine+WT.nacelle) + WT.fuel + (WT.empty-WT_refaircraft) + WT.payload;     %[N] take-off weight

        %evaluate cruise drag
        Cl = WT.takeoff/(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*S_ref);                  %[-]
        Cd = Cd0_cr + K1_cr*Cl^2 + Cdw_cr + Cdt_cr;                                 %[-]
        D_cr = Cd*(0.5*rho_cr*(FCONDATA.mach*a_cr)^2*S_ref);                        %[N]

        %evaluate cruise mission constraints (Brequet range equation)
        cruise_range = (FCONDATA.mach*a_cr)*(WT.takeoff)/(D_cr*PROPDATA.SFC)*log(WT.takeoff/(WT.takeoff-WT.fuel));    %[m]

        %evaluate error
        error = [abs(number_of_engines*PROPDATA.Tnet - D_cr) abs(cruise_range - design_range)];
        iteration = iteration + 1;
        
        if sum(error < tolerance)~=2   %when this is 2 both errors are within tolerances
            %change massflow and fuel weight
            MODELDATA.Ws0 = D_cr/(number_of_engines*PROPDATA.Tnet)*MODELDATA.Ws0;
            WT.fuel = design_range/cruise_range*WT.fuel;
        else
            thrust_exit_flag = 1;
        end
    end %while loop
            
    %evaluate penalty functions
    g = [];
            
    %check input ranges
    for u=1:N
        g_lower = max([0 -population(l,u)+input_range(u,1)]);
        g_upper = max([0 population(l,u)-input_range(u,2)]);
        g = [g; g_lower; g_upper];
    end

    %additional constraints
    g(N*2+1) = max([0 -PROPDATA.POINTDATA.blade_height*1000+min_hbl]);   %minimal h_bl for high pressure compressor
    g(N*2+2) = max([0 -PROPDATA.POINTDATA.pi.hpt+min_hptpr])*100;        %minimal hptpr (*100 for scaling)
    g(N*2+3) = max([0 -PROPDATA.POINTDATA.pi.ipt+min_iptpr])*100;        %minimal iptpr (*100 for scaling)
    g(N*2+4) = max([0 PROPDATA.POINTDATA.Tt.s3-max_t3]);                 %maximal hpc exit temperature in cruise
    g(N*2+5) = max([0 PROPDATA.POINTDATA.Tt.s48-max_t48]);
    
    penalty = sum(g.^2);
    constraints = (g-0.01*g) > 0;       %if g larger than zero (with 1%tolerance) then constraint is active

    %evaluate fitness value
    fitness = WT.fuel + penalty*1000000;      %scale penalty to have effect on relative large WT.takeoff
    
    %write additional data to PROPDATA
    PROPDATA.WT = WT;
    PROPDATA.blade_height = PROPDATA.POINTDATA.blade_height;
    
    
    %store data
    population(l,N+1) = fitness;
    details(l,1) = PROPDATA;
    
    catch
        population(l,N+1) = 1e14;
        details(l,1) = PROPDATA;
    end

    %organize population
    %[population, index] = sortrows(population,N+1);
    %details = details(index);
    %save GA_globalsearch_test population details;
    
    %print information
    t = toc;
    disp(sprintf('\n\nTop-25 designs:'));
    for k=1:min([l, 25])
        disp(sprintf('%s. \t %2.3f \t %1.3f \t %2.3f \t %4.3f \t %g \t %g', num2str(k), population(k,1), population(k,2), population(k,3), population(k,4), population(k,5), details(k,1).WT.takeoff));
    end
    disp(sprintf('design nr. %s, in %g sec', num2str(l), t));
end

%% Calculate sensitivity

sensitivity = (population(1:N,N+1)-population(N+1:N+N,N+1))./epsilon';

disp(sprintf('\nSensitivity: \t %g \t %g \t %g \t %g', sensitivity(1), sensitivity(2), sensitivity(3), sensitivity(4))); 


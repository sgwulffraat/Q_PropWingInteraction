% -------------------------------------------------------------------------
% GA_propulsion
% purpose:  Performs optimisation runs for the propulsion cases
% requires: randint.m
%           GA_fitness_propulsion
% inputs:   -
% outputs:  GADATA (structure containing optimisation data)
% 
% author:  Erwin Kok
% -------------------------------------------------------------------------
%% Define constants
%

%clear command window
clc;
clear all;

%define propulsion_type
propulsion_type = 'bli';

%write data to display
fprintf(1,'Genetic Algorithm v1.1')
fprintf(1,'\n\tinitializing population')

%start laptimer
tic;

%define options for genetic algorithm
options.sampling_exponent = 0.99;
options.p_mutation = 0.6;
options.p_minmutation = 0.2;
options.mut_NUN_parameter = 5;
options.tournament_size = 4;
options.p_crossover = 0.6;
options.exploration_factor = 0.5;
options.progress_flag = false;
options.min_progress = 1e-15;
options.noprogress_number_generations = 500;
options.noprogress_toplevel = 0.4;
options.max_generations = 10;
options.display_generation_interval = 50;

%define population size
population_size = 5;
chromosome_length = 4;

%define input range
input_range = [10.3 10.5; 1.64 1.68; 55 56; 1625 1625];        %BPR FPR OPR TET 

%define number of elites
elites = 1;

%load Thermodynamic data (GASDATA), Turbofan model data (MODELDATA) and Flight condition data (FCONDATA)
if strcmpi(propulsion_type,'classic')
    definition_data_classic;
elseif strcmpi(propulsion_type, 'bli')
    definition_data_bli;
end

%set propulsion system parameters
psystem.Ding_T = 0.20;              %[-]    amount of ingested drag
psystem.Tmetal_limit = 1030;        %[K]    maximum metal temperature
psystem.pi_intake = 0.97;           %[-]    total pressure loss in intake and duct
psystem.D_W0 = 0.3*2.5;                 %[N/kg] installation drag = 2.5 N per kg mass flow
psystem.beta_weight_nacelle = 0.5;    %[-]    weigth reduction nacelle
psystem.number_of_engines = 12;      %[-]    number of engines
psystem.WT_ref_propsystem = 3*5000*9.81;         %[N]    weight of reference propulsion system

%set aircraft parameters
aircraft.Cd0_cr = 0.0080;               %[-]    cruise parasite drag coeffient (Cd = Cd0 + Cdw + K1*Cl^2 + Cdt)
aircraft.K1_cr = 0.0510;                %[-]    cruise induced drag factor
aircraft.Cdt_cr = 0;                    %[-]    cruise trim drag coefficient 
aircraft.Cdw_cr = 0.0020;               %[-]    cruise wave drag coefficient
aircraft.S_ref = 1335.4;                %[m^2]  reference area
WT.empty = 133125*9.81;     %[N] aircraft empty weight (without engines)
WT.payload = 113000*9.81;   %[N] normal payload weight

%set design constraints
constraints.max_t3 = 850;       %[K]  maximal hpc exit temperature in cruise
constraints.max_t48 = 1100;     %[K]  maximal lpt inlet temperature in cruise
constraints.min_hbl = 11;       %[mm] minimal high pressure compressor blade height
constraints.min_hptpr = 0.25;   %[-]  minimal hpt pressure ratio (max 1:4)
constraints.min_iptpr = 0.25;   %[-]  minimal ipt pressure ratio (max 1:4)
constraints.design_range = 12500000; %[m] minimal range

%set speed of sound and density at cruise
a_cr = get_ISAdata(FCONDATA.altitude, 0, 'speedofsound');
rho_cr = get_ISAdata(FCONDATA.altitude, 0, 'density');

%% Initialize random population
%

%initialize random number genetator
rand('twister', sum(100*clock));

%initialize population array
population = zeros(population_size,chromosome_length+2);

%initialize average- and best fitness value array
avg_fitness_value = zeros(population_size,1);
best_fitness_value = zeros(population_size,1);

%create random population and evaluate fitness values
for i=1:population_size         %for each individual
    population(i,1:chromosome_length) = rand(1,chromosome_length).*(input_range(:,2)'-input_range(:,1)') + input_range(:,1)';
    [population(i,chromosome_length+1), details] = GA_fitness_propulsion(population(i,1:chromosome_length), WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type);
    add_data(i,1) = details;
    if mod(i,population_size/5)==0
        fprintf(1,'.')
    end
end

%sort population
[population, index] = sortrows(population,chromosome_length+1);
add_data = add_data(index);

%write data to display
fprintf(1,'\tdone')


%% Mainloop - initialize
% 

%write data to display
fprintf(1,'\n\tinitializing mainloop.....')

%set generation number, exitflag and noprogress_count
generation = 1;
exit_flag = [];
noprogress_count = 0;

%create mutation probability matrix (mut_ratios) which contains probabilities for every mutation operator
mut_ratios(1:2,1) = options.p_mutation/2;

%store initial data
GADATA.init.population = population;
GADATA.init.mut_ratio1 = mut_ratios(1);
GADATA.init.mut_ratio2 = mut_ratios(2);
GADATA.init.details = add_data;

%write data to display
fprintf(1,'\tdone')
fprintf(1,'\n\tmainloop:')

%% Mainloop - loop
% 

while isempty(exit_flag)
    
    %obtain lap time
    laptime(generation) = toc;
    
    %calculate average fitness value
    fitness_avg = sum(population(1:floor(population_size*options.noprogress_toplevel),chromosome_length+1))/(population_size*options.noprogress_toplevel);
    
    %write data to display
    if mod(generation,options.display_generation_interval) == 0
        fprintf(1,'\n\t\tgeneration %g', generation)
    end

    %---------------------------------------------------------------------
    % pick elites from population
    if elites > 0
        stored_elites = population(1:elites,:); %store elites
    end

    %---------------------------------------------------------------------
    % exponential Rank Mapping function
    fitness_sc = 1;      %scaled fitness value
    tot_fitness_sc = 0;  %total of scaled fitness values

    fitness = population(:,chromosome_length+1);
    
    for i=1:population_size
        fitness(i) = fitness_sc;                            %map fitness(i) to f (best becomes 1, 2nd best 1*samp_exp, 3rd best 1*samp_exp^2 and so on..)
        tot_fitness_sc = tot_fitness_sc + fitness_sc;       %update total scaled fitness
        fitness_sc = fitness_sc*options.sampling_exponent;  %update scaled fitness value
    end

    avg_fitness_sc = tot_fitness_sc/population_size;    %average scaled fitness value
    exp_offspring = fitness./avg_fitness_sc;            %expected number of offspring
    
    population(:,chromosome_length+2) = exp_offspring;  %last column becomes expected number of offspring
    
    %---------------------------------------------------------------------    
    %suffle population (create old_population which is shuffled version of population)
    old_population = zeros(population_size,chromosome_length+2);
    old_add_data = add_data;
    
    for i=1:population_size
        j = randint(i,population_size);         %obtain random integer between i and population_size
        old_population(i,:) = population(j,:);  %shuffle old_population
        population(j,:) = population(i,:);      
        old_add_data(i) = add_data(j);
        add_data(j) = add_data(i);
    end

    %---------------------------------------------------------------------
    %Stochastic Universal Sampling 
    parents = zeros(population_size,1);    %initialize parents array
    exp_offspring = old_population(:,chromosome_length+2);  %obtain expected offspring
    
    num = rand(1);  %obtain random number
    picked = 1;     %if picked exceeds next integer value current individual becomes parent    
    for i=1:population_size
        num = num + exp_offspring(i);
        while picked < num
            parents(picked) = i;
            picked = picked + 1;
        end
    end
    
    %---------------------------------------------------------------------    
    %one-point BLX-alpha Crossover 
    offspring = zeros(population_size,chromosome_length+2);     %initialize offspring array
    mate_population = old_population(parents,:);            %obtain mating population
    
    for i=1:population_size
        parent1 = mate_population(i,:);     %pick first parent
        
        p = rand(1);
        if p <= options.p_crossover  %perform crossover
            l = randint(1,population_size);
            parent2 = mate_population(l,:); %pick second parent

            k = randint(1,chromosome_length); %pick random crossover point
            c_min = min([parent1(k) parent2(k)]);
            c_max = max([parent1(k) parent2(k)]);
            I = c_max - c_min;
            
            r = rand(1);        %pick random number
            offspring(i,:) = mate_population(i,:);   %copy parent
            offspring(i,k) = r*(c_max+2*I*options.exploration_factor-c_min) + c_min - I*options.exploration_factor;   %apply BLX-alpha crossover
        else
            offspring(i,:) = parent1;
        end
    end
    
    %---------------------------------------------------------------------
    %evaluate fitness offspring
    for i=1:population_size
        [offspring(i,chromosome_length+1), details] = GA_fitness_propulsion(offspring(i,1:chromosome_length), WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type);
        add_data(i,1) = details;
    end

    %---------------------------------------------------------------------
    %Tournement selection of size ts_size and with replacments
    merged_population = [old_population; offspring];                    %define merged_population
    winners = zeros(population_size,chromosome_length+2);               %initialize winners array
    candidates = zeros(options.tournament_size,chromosome_length+2);    %initialize candidates array
    
    for i=1:population_size     %pick ''population_size'' winners
        A = randint(1,2*population_size,options.tournament_size,1); %size(A) = [options.tournament_size x 1], contains random integers in [1,2*population_size] 
        candidates = merged_population(A,:);
        [temp, index] = min(candidates(:,chromosome_length+1));     %chromosome_length+1 column contains fitness values
        population(i,:) = candidates(index,:);                      %store winner in population
    end

    %---------------------------------------------------------------------    
    % Dynamic mutation
    %   operator 1: random mutation
    %   operator 2: non-uniform mutation
    progress_mut1 = 0;
    progress_mut2 = 0;
    mut1_counter = 0;
    mut2_counter = 0;
        
    for i=1:population_size
        p = rand(1);
        if p < mut_ratios(1)    %perform mutation operator 1: random mutation
            k = randint(1,chromosome_length); %gene which will be mutated 
            r = rand(1,1);                    %random number to determine new value for gene k
            R = input_range(k,:);             %get range [a,b] of kth gene

            population(i,k) = r*(R(2)-R(1)) + R(1);

            [fitness, details] = GA_fitness_propulsion(population(i,1:chromosome_length), WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type);
            add_data(i,1) = details;

            dprogress_mut1 = max([population(i,chromosome_length+1) fitness]) - fitness;         %progress into minimizing direction
            population(i,chromosome_length+1) = fitness;    %update fitness value in population
            
            progress_mut1 = progress_mut1 + dprogress_mut1;
            mut1_counter = mut1_counter + 1;
        end

        p = rand(1);
        if p < mut_ratios(2)    %perform mutation operator 2: non-uniform mutation
            func = @(g,y,r,d,gmax) y*(1-r^((1-g/gmax)^d));  %create anonymous function with handle func
            k = randint(1,chromosome_length);   %gene which will be mutated (M-2, because fitness and exp offspring are included)
            t = randint(0,1);                   %t defines plus or minus operation
            r = rand(1);                        %random number as input for func
            R = input_range(k,:);               %get range [a,b] of kth gene

            if t == 0
                u = func(generation, R(2)-population(i,k), r, options.mut_NUN_parameter, options.max_generations);    %get func(....)
                population(i,k) = population(i,k) + u;                      %mutate kth gene
            else
                u = func(generation, population(i,k)-R(1), r, options.mut_NUN_parameter, options.max_generations);    %get func(....)
                population(i,k) = population(i,k) - u;                      %mutate kth gene
            end

            [fitness, details] = GA_fitness_propulsion(population(i,1:chromosome_length), WT, aircraft, psystem, constraints, input_range, chromosome_length, propulsion_type);
            add_data(i,1) = details;
            
            dprogress_mut2 = max([population(i,chromosome_length+1) fitness]) - fitness;   %progress into minimizing direction
            population(i,chromosome_length+1) = fitness;    %update fitness value in population
            
            progress_mut2 = progress_mut2 + dprogress_mut2;
            mut2_counter = mut2_counter + 1;            
         end
    end

    %compute relative progress
    progress_mut1 = progress_mut1/mut1_counter;
    progress_mut2 = progress_mut2/mut2_counter;

    %compute new mut_ratios matrix if progress has changed
    if progress_mut1+progress_mut2 ~= 0
        mut_ratios(1) = progress_mut1/(progress_mut1+progress_mut2)*(options.p_mutation-2*options.p_minmutation) + options.p_minmutation;
        mut_ratios(2) = progress_mut2/(progress_mut1+progress_mut2)*(options.p_mutation-2*options.p_minmutation) + options.p_minmutation;
    end

    %--------------------------------------------------------------------- 
    %sort population
    [population, index] = sortrows(population,chromosome_length+1);
    add_data = add_data(index);

    %--------------------------------------------------------------------- 
    %insert elites
    if elites > 0    %elites enabled
        for j=1:elites
            present_flag = false;
            for i=1:population_size
                if population(i,1:chromosome_length) == stored_elites(j,1:chromosome_length)
                    present_flag = true;        %chromosome already present
                    break;
                end
            end
            if ~present_flag
                population(population_size+1-j,:) = stored_elites;
            end
        end
        [population, index] = sortrows(population,chromosome_length+1);  %sort population again
        add_data = add_data(index);
    end
    
    %---------------------------------------------------------------------    
    %compute progress of top individuals (top 10% of popopulation) towards minimum
    fitness_avg_new = sum(population(1:floor(population_size*options.noprogress_toplevel),chromosome_length+1))/(population_size*options.noprogress_toplevel);
    progress = fitness_avg_new-fitness_avg;

    %---------------------------------------------------------------------    
    %write data to structure GADATA
    gen.population = population;
    gen.mut_ratio1 = mut_ratios(1);
    gen.mut_ratio2 = mut_ratios(2);
    gen.progress = progress;
    gen.avg_fitness = fitness_avg_new;
    gen.details = add_data;
    GADATA.data(generation) = gen;
    
    %---------------------------------------------------------------------    
    %update loop-parameters
    generation = generation + 1;     %update generation number
        
    %check number of generations
    if generation > options.max_generations
        exit_flag = 5;
    end
    
    %check progress if progress_flag = true
    if options.progress_flag
        if abs(progress) < options.min_progress
            noprogress_count = noprogress_count + 1;
            if noprogress_count > options.noprogress_number_generations
                exit_flag = 1;
            end
        else %reset noprogress counter
            noprogress_count = 0;
        end
    end
    
    %---------------------------------------------------------------------
    %update fitness values 
    avg_fitness_value(generation-1) = fitness_avg_new;
    best_fitness_value(generation-1) = population(1,chromosome_length+1);
    
    %---------------------------------------------------------------------    
    %write data to display
    if mod(generation-1, options.display_generation_interval) == 0
        fprintf(1,'\t avg: %g \t bst: %g \t prgss: %g \t mt1: %g \t mt2: %g',avg_fitness_value(generation-1), best_fitness_value(generation-1), progress, mut_ratios(1), mut_ratios(2))
    end
end

%write data to GADATA
GADATA.avg_fitness_value = avg_fitness_value;
GADATA.best_fitness_value = best_fitness_value;
GADATA.laptime = laptime;

%write data to display
fprintf(1,'\nOptimisation completed...')






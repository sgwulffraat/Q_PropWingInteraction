%% --------------------------------------------------------------------
% OFFD_simulation
% purpose: performs newton raphson iteration of off-design point 
%           performance calculation
% requires: OFFD_performance_model
% 
% outputs: OFFPOINTDATA (contains off-design point data)
%          error (contains data from convergence errors)
% author:  Erwin Kok

% Inputs
% M: current Mach
% h: current altitude [m]
% Mdes: design Mach 
% hdes: design altitude [m]
% BPR: bypass ratio
% TT4: turbine inlet temperature
% --------------------------------------------------------------------
%% Initialize simulation
function [SFC] = OFFD_simulation(M,h,Mdes,hdes,BPR,TT4)
clear FCONDATA MODELDATA CONTROLDATA POINTDATA LIMITERSDATA
global GASDATA

FCONDATA.altitude = m2ft(hdes);      % Altitude [ft]
FCONDATA.mach = Mdes;           % Mach number [-]
FCONDATA.off_altitude = m2ft(h);
FCONDATA.off_mach = M;
MODELDATA.bypass_ratio = BPR; 

%% Load classic propulsion data
definition_data_classic;

%% Run design point
POINTDATA = DSGN_performance_model(FCONDATA, MODELDATA, 0,0,0); %options are off

%% Specify off-design data
sim_type = 'limiter';
%controlvar = 1.05; %specify offdesign speed of hpc spool (simtype = 'ZXNH')
%controlvar = 1800;  %specify offdesing combustor temperature (simtype = 'ZT4')
controlvar = 0;     %not necessary for limiters case (simtype = 'limiter')
%  FCONDATA.off_altitude = 35000;
%  FCONDATA.off_mach = 0.78;
FCONDATA.off_dtemperature = 0;

%% Specify limiters and options
%define limiters (simtype = 'limiter')
limiter.name = 'Tt.s3';
limiter.value = 850;
LIMITERSDATA(1) = limiter;
limiter.name = 'Tt.s41';
limiter.value = TT4;
LIMITERSDATA(2) = limiter;

%define options
options.max_iterations = 1;
options.tolerance = 0.001;
toleranceSFC = 0.001;

%% Guess initial control_0 (10x1 for ZXNH and ZT4, 11x1 for limiter)
control_0 = [1.05015; 1.06702; 1.0526; 0.915077; 1.04477; 1.08641; 1.01814; 1.05662; 1.2368; 0.9338; 1.00];    %guess initial 'control_0'
N = length(control_0);

%% Compute error at 'control_0'
CONTROLDATA = create_controldata(sim_type, control_0, controlvar, MODELDATA);
[OFFPOINTDATA, error_0] = eval_offdesign_error(sim_type, FCONDATA, MODELDATA, POINTDATA, CONTROLDATA, LIMITERSDATA);

% Set-up some iteration variables
iteration = 0;
J = zeros(N,N);
epsilon = 0.01;
exit_flag = [];
SFCold = 0;

while isempty(exit_flag);
    iteration = iteration + 1;

    for i=1:N
        % error at small deviation from 'control_0'
        control = control_0;
        control(i,1) = control(i,1) + epsilon;
        CONTROLDATA = create_controldata(sim_type, control, controlvar, MODELDATA);
        [OFFPOINTDATA, error] = eval_offdesign_error(sim_type, FCONDATA, MODELDATA, POINTDATA, CONTROLDATA, LIMITERSDATA);
        
        J(:,i) = (error-error_0)/epsilon;
    end
    
    % perform Gaussian elimination and set new 'control_0'
    d_control_0 = gaussElim(J,-error_0);
    control_0 = control_0 + d_control_0;
    
    % error at new 'control_0'
    control = control_0;
    CONTROLDATA = create_controldata(sim_type, control, controlvar, MODELDATA);
    [OFFPOINTDATA, error_0] = eval_offdesign_error(sim_type, FCONDATA, MODELDATA, POINTDATA, CONTROLDATA, LIMITERSDATA);
    
    %check if maximum number of iterations is exceeded
    if iteration > options.max_iterations
        exit_flag = 5;
    end

    %check if errors are within specified tolerance
    if (sum(abs(error_0)<options.tolerance))==N
        exit_flag = 1;
    end
    
    %check if errors are within specified tolerance
    if abs(SFCold-OFFPOINTDATA.SFC)*3600 < toleranceSFC
        exit_flag = 2;
    end
    SFCold = OFFPOINTDATA.SFC;
end

% Display results
% disp(sprintf('Ncorr_rel.lpc = %g', CONTROLDATA.speed_lpc))
% disp(sprintf('Ncorr_rel.ipc = %g', CONTROLDATA.speed_ipc))
% disp(sprintf('Ncorr_rel.hpc = %g', CONTROLDATA.speed_hpc))
% disp(sprintf('beta.lpc = %g', CONTROLDATA.beta_lpc))
% disp(sprintf('beta.ipc = %g', CONTROLDATA.beta_ipc))
% disp(sprintf('beta.hpc = %g', CONTROLDATA.beta_hpc))
% disp(sprintf('beta.hpt = %g', CONTROLDATA.beta_hpt))
% disp(sprintf('beta.ipt = %g', CONTROLDATA.beta_ipt))
% disp(sprintf('beta.lpt = %g', CONTROLDATA.beta_lpt))
% disp(sprintf('T04 = %g', CONTROLDATA.T04))
% disp(sprintf('Bypass_ratio = %g', CONTROLDATA.bypass_ratio))
SFC = OFFPOINTDATA.SFC*3600;
    
    
%% Function to define the optimization workspace for a plate
% In this function all the settings for the optimization routine are
% defined and then stored in a mat file 'opt_settings_plate.mat'. 
% Subsequently this mat-file is loaded in the optimization function.

function createOptWorkspace_plate()

% Optimization routine settings
B_disp_all_designs = 0;   % boolean on whether a graphical representation 
                          % should be made of every design
B_disp_exceloutput = 0;   % boulean on wheter excel compatible output 
                          % should be displayed in the command window
B_figures = 0;            % boolean on whether figures should be made
B_manual_mode = 0;        % boolean on whether manual stringer optimization 
                          % is performed (nogen is then set to 1 and
                          % dgenmax is set to 0)
                         
% Set loading type and limit load according to design method
sf = 1.5;                 % safety factor (S5.1.3.1 p73)
load_type = 'shear';

% Define the rules for the lay-up of the member laminates
perc10Rule = 10;       % percentage used for the '10% rule' (C11.1 DR4)
maxtplystacks = 0.8e-3;% maximum thickness of same ply stack (C11.1 DR5)
B45outside = 1;        % boolean on whether +/-45's are required at the 
                       % outside of the laminate (C11 DR19)
Bcrip = 0;             % boolean on crippling considerations (C8.5.2 p202)
Bfast = 0;             % boolean on whether 40% +/- 45's are required 
                       % from fastener considerations (C8.7 p214) 

% Knockdown factors on ply strengths (C5.6.1 eq5.1)
fETW = 0.8;  % worst environmental conditions
fBVID= 0.65; % barely visible impact damage
fMAT = 0.8;  % material scatter

% Reduced ply strengths (based on AS4/8552)
XT = 2068.2e6; % Longitudinal tensile strength 
XC = 1500e6;   % Longitudinal compressive strength 
YT = 95e6;     % Transverse tensile strength 
YC = 270e6;    % Transverse compressive strength 
S  = 110e6;    % Shear strength

% Save all variables in the workspace to a mat-file
save('Opt_Settings\opt_settings_plate.mat')

end
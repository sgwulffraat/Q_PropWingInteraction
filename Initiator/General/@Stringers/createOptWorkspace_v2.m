%% Function to define stringer optimization workspace
% In this function all the settings for the optimization routine are
% defined and then stored in a mat file 'opt_settings.mat'. Subsequently
% this mat-file is be loaded in the optimization function.

% input
% stringers: structure with stringer definition
% ind_str: index denoting stringer from stringers structure to be optimized

% output
% opt_settings.mat: mat-file with optimization settings

function createOptWorkspace_v2()

% Optimization routine settings
B_disp_all_designs = 0;   % boolean on whether a graphical representation 
                          % should be made of every design
B_disp_output = 0;        % boolean on whether the text file should be
                          % opened in MATLAB                          
B_disp_exceloutput = 0;   % boulean on wheter excel compatible output 
                          % should be displayed in the command window
B_disp_figures = 0;       % boolean on whether the figures should be 
                          % displayed                          
B_save_figures = 0;       % boolean on whether the graphical representation 
                          % of the optimum design should be saved, as well
                          % as the overview graphs with all subdesigns
B_manual_mode = 0;        % boolean on whether manual stringer optimization 
                          % is performed (nogen is then set to 1 and
                          % dgenmax is set to 0)

% Set the stringer and loading definition

sf = 1.5;                 % safety factor (S5.1.3.1 p73)

% Set loading type and limit load according to design method
load_type = 'dual';

% Set initial laminates
layupshort1 = [45 0 90];
midply1 = NaN;
layupshort2 = [45 0 90];
midply2 = NaN;

% Optimization settings
b_ub = 30e-2;         % upper bound on the member widths
options = optimset('Algorithm','sqp',...
                   'Display','off'); % optimization settings

% Colomn buckling coefficient (C8.3 p189)
cbucks_col = [1.00;   % simply supported / load, load
              1.88;   % pinned, pinned / load, shear load
              7.56;   % fixed, fixed   / load, shear load
              2.05;   % fixed, pinned  / load, load
              5.32;   % fixed, pinned  / load, shear load
              0.25;   % fixed, free    / load, load
              0.80];  % fixed, free    / load, shear load

% Define the rules for the lay-up of the member laminates
perc10Rule = 10;       % percentage used for the '10% rule' (C11.1 DR4)
maxtplystacks = 0.8e-3;% maximum thickness of same ply stack (C11.1 DR5)
B45outside = 1;        % boolean on whether +/-45's are required at the 
                       % outside of the laminate (C11 DR19)

% Requirements from design rules
minbweb = 18e-3;    % minimum web height (C11.3 DR19)
minbfla1 = 12.7e-3; % minimum flange width (C11.3 DR18)
minbfla2 = 19e-3;   % minimum flange width (C11.3 DR18)
mintlam = 0.5e-3;   % minimum laminate thickness (C11.3 DR17)
loadbound = 6.7e3;  % boundary between lighly and highly loaded structure
                    % (= 1500 lbs)
percmaxtofb = 10;   % maximum percentage of the thickness w.r.t. the width
                    
% Material properties
% Ply stiffnesses, thickness and density (based on AS4/8552)
mat = [131e9 11.7e9 4.5e9 0.30 0.19e-3 1609];

% Ply strengths (based on AS4/8552)
XT = 2068.2e6; % Longitudinal tensile strength 
XC = 1500e6;   % Longitudinal compressive strength 
YT = 95e6;     % Transverse tensile strength 
YC = 270e6;    % Transverse compressive strength 
S  = 110e6;    % Shear strength
strengths = [XT XC YT YC S];

% Knockdown factors on ply strengths (C5.6.1 eq5.1)
fETW = 0.8;  % worst environmental conditions
fBVID= 0.65; % barely visible impact damage
fMAT = 0.8;  % material scatter
fKD = [fETW fBVID fMAT];

% Reset optimization settings
if B_manual_mode == 1
    nogen = 1;
end

% Save all variables in the workspace to a mat-file
save(strcat('Opt_Settings\opt_settings_stringer.mat'))

end
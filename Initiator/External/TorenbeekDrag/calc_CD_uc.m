%**************************************************************************
% calc_CD_uc calculates drag due to extension of a retractable
% undercarriage.
% Based on section G-6. of Torenbeek's Synthesis of Subsonic
% Airplane Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_uc] = calc_CD_uc(N_bg_f, N_wb_f, S_ft, N_bg_r, N_wb_r, ...
    S_rt, l_uc, S_w, b_w, CL, DELTA_f_CL0, S_wf, foldername, ...
    Undercarriage)

if Undercarriage == 1
	

% Calculate the total frontal area of the front tires.
sumS_ft = N_bg_f * N_wb_f * S_ft;


% Calculate the total frontal area of the rear tires.
sumS_rt = N_bg_r * N_wb_r * S_rt;


% (G-65), Basic undercarriage drag coefficient.
CD_uc_basic = (1.5  * sumS_ft + 0.75 * sumS_rt) / S_w;


% The mean geometric chord of the wing.
c_g = S_w / b_w;


% (G-67), Function F_uc, needed for equation (G-64).
F_uc = (1 - 0.04 * (CL + DELTA_f_CL0 .* (1.5 * S_w / S_wf - 1)) ./ ...
    (l_uc / c_g)) .^2;


% (G-64), Drag due to an extended undercarriage.
CD_uc = F_uc .* CD_uc_basic;

else CD_uc = 0;
	
end

% Saving the drag due to an extended undercarriage into txt-file.
fid = fopen([foldername, '/CD_uc.txt'] ,'wt');
fprintf(fid, '%d\n', CD_uc);
fclose(fid);
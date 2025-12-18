%**************************************************************************
% calc_DELTA_f_Cd_vo calculates the change in lift induced vortex drag due
% to flap deflection.
% Based on section G-4.2 of Torenbeek's Synthesis of Subsonic Airplane
% Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function DELTA_f_Cd_vo = calc_DELTA_f_Cd_vo(CL_ls, lambda_w, ...
    b_flapbegin, b_w, A_w, b_foverw, DELTA_f_cl, foldername)

% Define the lift interference factor Kff, Torenbeek suggest 1/3 as a good
% estimation on page 540.
Kff = 1/3;


%(G-50), Vortex induced drag factor for fuselage lift carry-over effects.
z = 0.07 / (1+  lambda_w) * (1 - Kff) ^2 * b_flapbegin / (b_w / 2);

% Load the data from figure G-22
load('Read_data/v_data')
load('Read_data/w_data')


% Perform a little trick to prevent Matlab from giving erroneous warnings.
v_data_ = v_data;
w_data_ = w_data;


% Interpolate the graphs from figure G-11 to obtain the induced drag factor
% v for the specific aircraft data
v = interp3(v_data_(:,:,:,1), ...
            v_data_(:,:,:,2), ...
            v_data_(:,:,:,3), ...
            v_data_(:,:,:,4), ...
            b_foverw, lambda_w, A_w, 'spline');
     
        
% Interpolate the graphs from figure G-11 to obtain the induced drag factor
% w for the specific aircraft data       
w = interp3(w_data_(:,:,:,1), ...
            w_data_(:,:,:,2), ...
            w_data_(:,:,:,3), ...
            w_data_(:,:,:,4), ... 
            b_foverw, lambda_w, A_w, 'spline');


%(G-49), Change in lift induced vortex drag due to flap deflection.
DELTA_f_Cd_vo = (w + z) * (DELTA_f_cl) ^2 + v * CL_ls * DELTA_f_cl;


% Saving the change in lift induced vortex drag due to flap deflection
% into txt-file.
fid = fopen([foldername, '/DELTA_f_Cd_vo.txt'] ,'wt');
fprintf(fid, '%d\n', DELTA_f_Cd_vo);
fclose(fid);
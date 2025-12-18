%**************************************************************************
% calc_CL_ls calculates the lift coefficient in the low speed condition. It
% does this by assing the change in CL due to flap deployment with the CL
% in clean configuration.
% Based on section G-3.1 : G-3.2 of Torenbeek's Synthesis of Subsonic
% Airplane Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CL_ls DELTA_f_cl DELTA_f_CL0] = ...
    calc_CL_ls(c_w_flap, CL, eta_delta, alpha_delta, A_w, b_foverw, ...
    lambda_w, DELTA_f_cl0, CL_alpha, cl_alpha, b_flapbegin, b_w, S_w, ...
    b_f_cutout, foldername)


% ASSUMTION; the cl-alpha curve only shifts up and left when deploying the
% flaps, the gradient stays constant. And thus the DELTA_f_cl equals
% DELTA_f_cl0 for al values of alpha on the linear part of the curve.
DELTA_f_cl = DELTA_f_cl0;


% (G-23), Two dimensional flap effectiveness parameter
alpha_delta_cl = eta_delta * alpha_delta;


% Load the data from figure G-11 and G-12
load('Read_data/Kc_data')
load('Read_data/Kb_data')


% Perform a little trick to prevent Matlab from giving erroneous warnings.
Kc_data_ = Kc_data;
Kb_data_ = Kb_data;

% Interpolate the graphs from figure G-11 and G-12 to get the flap chord
% factor and the span factor respectively for the specific aircraft data.
K_c = interp2(Kc_data_(:,:,1), Kc_data_(:,:,2), Kc_data_(:,:,3), ...
              A_w, alpha_delta_cl, 'cubic');
          
K_b = interp2(Kb_data_(:,:,1), Kb_data_(:,:,2), Kb_data_(:,:,3), ...
              b_foverw, lambda_w, 'cubic');

% The three-dimensional flap effectiveness parameter can be obtained in the
% way described just belof (G-23) in Torenbeek.
alpha_delta_CL = K_c .* alpha_delta_cl;


% (G-21) Increase in three-dimensional lift coefficient due to flap
% deployment.
DELTA_f_CL0 = DELTA_f_cl0 * (CL_alpha / cl_alpha) * ...
                            (alpha_delta_CL / alpha_delta_cl)*  K_b;

% (G-30) Correction in CL due to wing/fuselage interference.
K_ff = 1 / 3;
DELTA_CL_flap_fuse_int = K_ff * 2 /(1 + lambda_w) * ...
    (b_flapbegin / (b_w / 2)) * DELTA_f_cl0;


% (G-31) Correction in CL due to flap cutouts.
DELTA_CL_flapcutout = -0.5 * (b_f_cutout * c_w_flap * 2) / ...
    S_w * DELTA_f_cl;


% The total three-dimensional lift coefficient with flaps deployed then
% becomes:
CL_ls = CL + DELTA_f_CL0 + DELTA_CL_flap_fuse_int + DELTA_CL_flapcutout;


% Saving the CL with flaps deployed into txt-file.
fid = fopen([foldername,'/CL_ls.txt'],'wt');
fprintf(fid,'%d\n',CL_ls);
fclose(fid);

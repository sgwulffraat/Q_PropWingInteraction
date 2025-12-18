%**************************************************************************
% calc_CD_S_w_vo calculates the lift-dependent drag of a wing due to
% trailing edge vortices.
% Based on section F-2.1 : F-2.2 of Torenbeek's Synthesis of Subsonic
% Airplane Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [CD_S_w_vo] = calc_CD_S_w_vo(dataDir,CL,LAMBDA_beta,betafactor,A_w, ...
    lambda_w,epsilon,S_w)

%**************************************************************************
% F-2.1 Untwisted plane wings (Vortex-induced drag)
%**************************************************************************

% Load the data from figure F-1
load([dataDir filesep 'delta_v_data']);

% Perform a little trick to prevent Matlab from giving erroneous warnings.
delta_v_data_ = delta_v_data;


% Interpolate the graphs from figure F-1 to obtain the v-factor of the
% specific aircraft data.
delta = 10.^interp3(delta_v_data_(:,:,:,1), ...
    delta_v_data_(:,:,:,2), ...
    delta_v_data_(:,:,:,3), ...
    delta_v_data_(:,:,:,4), ...
    LAMBDA_beta * 180 / pi, betafactor * A_w, lambda_w, ...
    'spline');


%F-9, Vortex drag coefficient for untwisted plain wing
CD_vo_u = (1+delta)*(CL.^2/(pi*A_w));



%**************************************************************************
% F-2.2 Drag due to twist (Vortex-induced drag)
%**************************************************************************

% Load the data from figure F-2
load([dataDir filesep 'beta_C01_data']);
beta_C01_data_ = beta_C01_data;


% Interpolate the graphs from figure F-2 for the specific aircraft data.
c01 = interp3(beta_C01_data_(:,:,:,1),beta_C01_data_(:,:,:,2),...
    beta_C01_data_(:,:,:,3),beta_C01_data_(:,:,:,4),LAMBDA_beta*180/pi,...
    lambda_w,betafactor*A_w,'spline')/betafactor;


% Load the data from figure F-3
load([dataDir filesep 'beta_C11_data']);
beta_C11_data_ = beta_C11_data;


% Interpolate the graphs from figure F-3 for the specific aircraft data.
c11 = interp3(beta_C11_data_(:,:,:,1),beta_C11_data_(:,:,:,2),...
    beta_C11_data_(:,:,:,3),beta_C11_data_(:,:,:,4),LAMBDA_beta*180/pi,...
    lambda_w,betafactor*A_w,'spline')/betafactor;


% F-21, The change in CD due to wing twist.
delta_epsilon_CD_vo = epsilon^2*c01+epsilon*CL*c11;


% Summating the different components and multiplying with the reference
% area, which for the wing is by defenition the wing area in this method.
CD_S_w_vo = (CD_vo_u+delta_epsilon_CD_vo)*S_w;


% Saving the lift-dependent drag of the wing due to trailing edge vortices
% into txt-file.
% fid = fopen([foldername, '/CD_S_w_vo.txt'] ,'wt');
% fprintf(fid, '%d\n', CD_S_w_vo);
% fclose(fid);

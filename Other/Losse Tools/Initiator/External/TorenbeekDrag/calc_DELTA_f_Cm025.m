%**************************************************************************
% calc_CD_S_w_vo calculates change in moment coefficient about the quarter
% chord due to flap deployment.
% Based on section G-3.3 of Torenbeek's Synthesis of Subsonic Airplane
% Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function DELTA_f_Cm025 = calc_DELTA_f_Cm025(flaptype, CL_ls, ...
    DELTA_f_cl, S_wf, S_w, c_f, c_prime, c_w_flap, delta_f, b_flaps, ...
    b_w, lambda_w, LAMBDA_w, A_w)


% (G-37)
cl = CL_ls + DELTA_f_cl * (1-S_wf / S_w);

% Ratio of c_prime over c at the spanlocation of the flap.
c_prime_over_c = c_prime/c_w_flap;
    

if flaptype == 1 || flaptype == 2.1 || flaptype == 2.2
    % For plain and split flaps.
    
    % Load the data from figure G-15.
    load('Read_data/mu1_plain_split_data')
    
    % Perform a little trick to prevent Matlab from giving erroneous
    % warnings.
    mu1_plain_split_data_ = mu1_plain_split_data;
    
    % Interpolate the graphs from figure G-15 for the specific aircraft
    % data to obtain the pitching moment function mu1.
    mu1 = interp2(mu1_plain_split_data_(:,:,1), ...
                  mu1_plain_split_data_(:,:,2), ...
                  mu1_plain_split_data_(:,:,3), ...
                  c_f / c_prime, delta_f * 180 / pi, 'cubic');


elseif flaptype == 3.1 || flaptype == 3.2 || ...
       flaptype == 4.1 || flaptype == 4.2
    % For all types of slotted flaps.
   
    % Load the data from figure G-15.
    load('Read_data/mu1_slotted_data')
   
    % Perform a little trick to prevent Matlab from giving erroneous
    % warnings.
    mu1_slotted_data_ = mu1_slotted_data;

    % Interpolate the graphs from figure G-15 for the specific aircraft
    % data to obtain the pitching moment function mu1.
    mu1 = interp1(mu1_slotted_data_(1,:), ...
                  mu1_slotted_data_(2,:), ...
                  c_f / c_prime, 'pchip');
end


% Load the data from figure G-16 and G-17
load('Read_data/mu2_data')
load('Read_data/mu3_data')

% Perform a little trick to prevent Matlab from giving erroneous
% warnings.
mu2_data_ = mu2_data;
mu3_data_ = mu3_data;

% Interpolate the graphs from figure G-16 for the specific aircraft
% data to obtain the correction factor for spart-span effect on pitching
% moment mu2.
mu2 = interp2(mu2_data_(:,:,1), ...
              mu2_data_(:,:,2), ...
              mu2_data_(:,:,3), ...
              b_flaps / b_w, lambda_w, 'cubic');
          
% Interpolate the graphs from figure G-17 for the specific aircraft
% data to obtain the pitching moment increment of flaps on sweptbach wings
% mu3.
mu3 = interp2(mu3_data_(:,:,1), ...
              mu3_data_(:,:,2), ...
              mu3_data_(:,:,3),...
              b_flaps / b_w, lambda_w, 'cubic');


%(G-35), Change in section pitching moment due to flap deflection
DELTA_f_cm25 = -mu1 * DELTA_f_cl * c_prime_over_c - cl/8 * ...
    c_prime_over_c * (c_prime_over_c-1);

%(G-36), Change in wing pitching moment due to flap deflection
DELTA_f_Cm025 = mu2 * DELTA_f_cm25 + 0.7 * A_w/(1+2/A_w) * mu3 * ...
    DELTA_f_cl * tan(LAMBDA_w);

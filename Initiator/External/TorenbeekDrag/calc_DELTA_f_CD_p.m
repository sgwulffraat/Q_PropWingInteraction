%**************************************************************************
% calc_DELTA_f_CD_p calculates the increment in wing profile drag due to
% flap deflection.
% Based on section G-4.1. of Torenbeek's Synthesis of Subsonic Airplane
% Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [DELTA_f_CD_p] = calc_DELTA_f_CD_p(CL, CL0, cdp, flaptype, ...
    delta_f, c_foverc, c_f, c_w_flap, toc_w, alpha_delta, c_prime, ...
    cl_alpha, b_flapend, b_flapbegin, c_w_flapbegin, c_w_flapend, ...
    DELTA_f_CL0, S_w, LAMBDA_w, foldername)


% Define the 2D profile drag for zero lift.
cd_p0 = cdp(1);


if flaptype == 1
    % For split flaps only
    
    % Load the data from figure G-21
    load('Read_data/Fdelta_data')
    
    % Perform a little trick to prevent Matlab from giving erroneous
    % warnings.
    Fdelta_data_ = Fdelta_data;
    
    
    % Interpolate the graphs from figure G-21 for the specific aircraft
    % data.
    Fdelta = interp2(Fdelta_data_(:,:,1), ...
                     Fdelta_data_(:,:,2), ...
                     Fdelta_data_(:,:,3), ...
                     delta_f * pi / 180, c_foverc, 'cubic');
    
                 
    % (G-47), Profile drag increment due to flap deflection at zero lift.
    DELTA_f_cd_p0 = 0.55 * (c_f / c_w_flap) * ...
        ((c_f / c_w_flap) / toc_w ^ (3 / 2)) ^ (2 / 9)* Fdelta;
    
    
else
    if flaptype == 2.1 || flaptype == 2.2
        % For open and closed plain flaps

        % Load the data from figure G-20 for plain flaps
        load('Read_data/Kd_plain_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings.
        Kd_plain_data_ = Kd_plain_data;


        % Interpolate the graphs from figure G-20 to obtain the factor kd
        % for the specific aircraft data.
        kd = interp1(Kd_plain_data_(1,:), ...
            Kd_plain_data_(2,:), ...
            delta_f * pi / 180, 'pchip');

        
    elseif flaptype == 3.1
        % For single slotted simple hinged flaps.
        
        % Load the data from figure G-20 for single slotted simple hinged
        % flaps
        load('Read_data/Kd_singleslotted_data')
        
        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings.
        Kd_singleslotted_data_ = Kd_singleslotted_data;
        
        
        % Interpolate the graphs from figure G-20 to obtain the factor kd
        % for the specific aircraft data.
        kd = interp1(Kd_singleslotted_data_(1,:), ...
                     Kd_singleslotted_data_(2,:), ...
                     delta_f * 180 / pi, 'pchip');
    
    
    elseif flaptype == 3.2
        % For single slotted Fowler flaps.
        
        % Load the data from figure G-20 for single slotted Fowler flaps.
        load('Read_data/Kd_1s_fowler_data')
        
        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings.
        Kd_1s_fowler_data_ = Kd_1s_fowler_data;
        
        
        % Interpolate the graphs from figure G-20 to obtain the factor kd
        % for the specific aircraft data.
        kd = interp1(Kd_1s_fowler_data_(1,:), ...
                     Kd_1s_fowler_data_(2,:), ...
                     delta_f * 180 / pi, 'pchip');
    
    
    elseif flaptype == 4.1 || flaptype == 4.2
        % For double slotted flaps.
        
        % Load the data from figure G-20 for double slotted Fowler flaps.
        load('Read_data/Kd_doubleslotted_data')
        
        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings.
        Kd_doubleslotted_data_ = Kd_doubleslotted_data;
        
        
        % Interpolate the graphs from figure G-20 to obtain the factor kd
        % for the specific aircraft data.
        kd = interp1(Kd_doubleslotted_data_(1,:), ...
                     Kd_doubleslotted_data_(2,:), ...
                     delta_f * 180 / pi, 'pchip');
            
    end
    
    
    %(G-46), Profile drag increment due to flap deflection at zero lift.
    DELTA_f_cd_p0 = kd .* cl_alpha .* alpha_delta .* (c_f / c_w_flap) .*...
        delta_f .* sin(delta_f) + cd_p0 * ((c_prime / c_w_flap) - 1);
    
end

% Two constants, needed in further equations. See Torenbeek page 544.
k_l=1;
K_23 = 1.15;


% Calculation of wing area with flaps, see G-13
S_wf=2*(c_w_flapbegin+c_w_flapend)/2 * (b_flapend-b_flapbegin);



% (G-48), Increment in wing profile drag due to flap deflection.
DELTA_f_CD_p = K_23 * S_wf / S_w * DELTA_f_cd_p0 * cos(LAMBDA_w) - ...
             k_l * cd_p0 * DELTA_f_CL0 * (CL - (CL0 + 0.25 * DELTA_f_CL0));
         
         
% Saving the increment in wing profile drag due to flap deflection into a
% txt-file.
fid = fopen([foldername, '/DELTA_f_CD_p.txt'] ,'wt');
fprintf(fid, '%d\n', DELTA_f_CD_p);
fclose(fid);

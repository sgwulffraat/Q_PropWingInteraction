%**************************************************************************
% calc_DELTA_f_cl calculates the change in cl at zero angle of attack when
% the flaps are deployed, for the different flap types.
% Based on section G-2.1 : G-2.2 of Torenbeek's Synthesis of Subsonic
% Airplane Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [DELTA_f_cl0 alpha_delta eta_delta c_prime] = ...
    calc_DELTA_f_cl(flaptype, delta_f, c_foverc, c_w_flap, c_f, CL0, ...
    foldername)


% Calculate the change in cl at zero angle of attack for the different flap
% types, according to equations (G-6) upto (G-11)


if flaptype == 1.
    % For split flaps.

    % Load the data from figure G-3.
    load('Read_data/eta_delta_split_data')

    % Perform a little trick to prevent Matlab from giving erroneous
    % warnings
    eta_delta_split_data_ = eta_delta_split_data;


    % Interpolate the graphs from figure G-3 to get the lift-effectiveness
    % factor for split flaps for the specific aircraft data.
    eta_delta = interp2(eta_delta_split_data_(:,:,1), ...
        eta_delta_split_data_(:,:,2), ...
        eta_delta_split_data_(:,:,3), ...
        delta_f * 180 / pi, c_foverc, 'spline');


    % extended chord, according to figure G-7. Note that the ratio c' over
    % c equals 1 for split and plain flaps.
    c_prime = c_w_flap;

    % (G-4)
    theta_f = acos(2 * c_f / c_prime - 1);

    % (G-3)
    alpha_delta = 1 - (theta_f- sin(theta_f)) / pi;

    % (G-6), Change in cl at zero angle of attack
    DELTA_f_cl0 = eta_delta * alpha_delta * cl_alpha * delta_f;


elseif flaptype == 2.1 || flaptype == 2.2
    % For plain flaps, both with open and with closed gap.

    if flaptype == 2.1
        % For plain flaps with open gaps.

        % Load the data from figure G4 for plain flaps with open gap.
        load('Read_data/eta_delta_plain_open_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings
        eta_delta_plain_open_data_ = eta_delta_plain_open_data;


        % Interpolate the graphs from figure G-4 to get the
        % lift-effectiveness factor for open plain flaps for the specific
        % aircraft data.
        eta_delta = interp2(eta_delta_plain_open_data_(:,:,1), ...
            eta_delta_plain_open_data_(:,:,2), ...
            eta_delta_plain_open_data_(:,:,3), ...
            delta_f * 180 / pi, c_foverc, 'cubic');

    elseif flaptype == 2.2
        % For plain flaps with closed gap.

        % Load the data from figure G4 for plain flaps with closed gap.
        load('Read_data/eta_delta_plain_closed_data')
        eta_delta_plain_closed_data_ = eta_delta_plain_closed_data;

        % Interpolate the graphs from figure G-4 to get the
        % lift-effectiveness factor for closed plain flaps for the specific
        % aircraft data.
        eta_delta = interp2(eta_delta_plain_closed_data_(:,:,1), ...
            eta_delta_plain_closed_data_(:,:,2), ...
            eta_delta_plain_closed_data_(:,:,3), ...
            delta_f * 180 / pi, c_foverc, 'cubic');

    end


    % Extended chord, according to figure G-7. Note that the ratio c' over
    % c equals 1 for split and plain flaps.
    c_prime = c_w_flap;

    % (G-4)
    theta_f = acos(2 * c_f / c_prime - 1);

    % (G-3)
    alpha_delta = 1 - (theta_f - sin(theta_f)) / pi;

    % (G-6), Change in cl at zero angle of attack.
    DELTA_f_cl0 = eta_delta * alpha_delta * cl_alpha * delta_f;


elseif flaptype == 3.1 || flaptype == 3.2
    % For single slotted flaps, both single hinged as fowlwer flaps.

    if flaptype == 3.1
        % For single slotted simple hinged flaps.

        % Load the data from figure G-5 for single slotted simple hinged
        % flaps.
        load('Read_data/eta_delta_simplehinged_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings
        eta_delta_simplehinged_data_ = eta_delta_simplehinged_data;


        % Interpolate the graphs from figure G-5 to get the
        % lift-effictiveness factor for single slotted simple hinged flaps.
        eta_delta = interp1(eta_delta_simplehinged_data_(1,:), ...
            eta_delta_simplehinged_data_(2,:), ...
            delta_f * 180 / pi, 'pchip');


        % Extended chord, according to figure G-7, average between line I-a
        % and I-b
        DELTA_c_over_c_f = interp1([15 60], [0.075 0.3], ...
            delta_f * 180 / pi, 'pchip');

    elseif flaptype == 3.2
        % For single slotted Fowler flaps.

        % Load the data from figure G-5 for single slotted  Fowler flaps.
        load('Read_data/eta_delta_1s_fowler_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings
        eta_delta_1s_fowler_data_ = eta_delta_1s_fowler_data;


        % Interpolate the graphs from figure G-5 to get the
        % lift-effectivness factor for single slotted Fowler flaps.
        eta_delta = interp1(eta_delta_1s_fowler_data_(1,:), ...
            eta_delta_1s_fowler_data_(2,:), ...
            delta_f * 180 / pi, 'pchip');


        % Extended chord, according to figure G-7, line IV-a
        DELTA_c_over_c_f = interp1([15 45], [0.49 0.64], ...
            delta_f * 180 / pi, 'pchip');

    end


    % DELTA_c, the effective chord extension due to flap deployment. See
    % figure G-7 for graphical interpretation.
    DELTA_c = c_f * DELTA_c_over_c_f;

    % c_prime, again, see figure G-7 for graphical interpretation
    c_prime = c_w_flap + DELTA_c;

    % (G-4)
    theta_f_prime = acos(2 * c_f / c_prime - 1);

    % (G-3)
    alpha_delta_prime = 1 - (theta_f_prime - sin(theta_f_prime)) / pi;

    % (G-9)
    DELTA_f_cl0_prime = 2 * pi * eta_delta * alpha_delta_prime * delta_f;

    % The ratio c_prime over c, needed in (G-8).
    c_prime_over_c = c_prime / c_w_flap;

    % (G-8) Change in cl at zero angle of attack
    DELTA_f_cl0 = DELTA_f_cl0_prime * c_prime_over_c + CL0 * ...
        (c_prime_over_c - 1);


elseif flaptype == 4.1 || flaptype == 4.2
    % For double slotted flaps, both with fixed van and with auxiliary
    % flap.

    if flaptype == 4.1
        % For double slotted flaps with fixed vane.

        % Load the data from figure G-6 for double slotted flaps with a
        % fixed vane.
        load('Read_data/eta_delta_doubleslottedfixedvane_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings
        eta_delta_doubleslottedfixedvane_data_ = ...
            eta_delta_doubleslottedfixedvane_data;


        % Interpolate the graphs from figure G-6 to get the
        % lift-effectiveness factor for double slotted flaps with a fixed
        % vane for the specific aircraft data
        eta_delta = interp1(eta_delta_doubleslottedfixedvane_data_(1,:),...
            eta_delta_doubleslottedfixedvane_data_(2,:),...
            delta_f * 180 / pi, 'pchip');


        % extended chord, according to figure G-7, line IV-a
        DELTA_c_over_c_f = interp1([15 45], [0.49 0.64], ...
            delta_f*180/pi, 'pchip');


        % DELTA_c, the effective chord extension due to flap deployment.
        % See figure G-7 for graphical interpretation.
        DELTA_c = c_f * DELTA_c_over_c_f;


        % c_prime, again, see figure G-7 for graphical interpretation
        c_prime = c_w_flap + DELTA_c;

        % (G-4)
        theta_f_prime = acos(2 * c_f / c_prime - 1);

        % (G-3)
        alpha_delta_prime = 1 - (theta_f_prime - sin(theta_f_prime)) / pi;

        % (G-9)
        DELTA_f_cl0_prime = 2 * pi * eta_delta * alpha_delta_prime * ...
            delta_f;

        % The ratio c_prime over c, needed in (G-8).
        c_prime_over_c = c_prime / c_w_flap;

        % (G-8) Change in cl at zero angle of attack
        DELTA_f_cl0 = DELTA_f_cl0_prime * c_prime_over_c + CL0 * ...
            (c_prime_over_c - 1);


    elseif flaptype == 4.2
        % For double slotted flaps with an auxiliary flap.

        % Split the total flap deploymentection into two parts; the deflection of
        % the forward flap and the deflection of the auxiliary flap
        % relative to the forward flap. ASSUMPTION: both values are half
        % the value of the total flap deflection.
        delta_fF = 0.5 * delta_f;
        delta_fA = 0.5 * delta_f;


        % Load the data from figure G-5 and G-6 for the most forward and
        % for the auxiliary flap
        load('Read_data/eta_delta_1s_fowler_data')
        load('Read_data/eta_delta_doubleslottedauxflap_data')

        % Perform a little trick to prevent Matlab from giving erroneous
        % warnings
        eta_delta_1s_fowler_data_ = eta_delta_1s_fowler_data;
        eta_delta_doubleslottedauxflap_data_ = ...
            eta_delta_doubleslottedauxflap_data;


        % interpolate the graphs from figure G-5 and G-6 to get the
        % lift-effectiveness factor for most forward flap and the auxiliary
        % flap
        eta_delta_forward = interp1(eta_delta_1s_fowler_data_(1,:), ...
            eta_delta_1s_fowler_data_(2,:), ...
            delta_fF * 180 / pi, 'pchip');

        eta_delta_aux = ...
            interp1(eta_delta_doubleslottedauxflap_data_(1,:), ...
            eta_delta_doubleslottedauxflap_data_(2,:), ...
            delta_fA, 'pchip');



        % calculate DELTA1_cl0 according to the method described unter
        % (G-11):

        % extended chord, according to figure G-7, line IV-b
        DELTA_c_over_c_f = interp1([15 60], [0.54 0.94], ...
            delta_f * 180 / pi, 'spline');


        % The ratio c_prime over c, needed in (G-8)
        c_prime_over_c = 1 + DELTA_c_over_c_f * c_f/c_w_flap;


        %c_prime, again, see figure G-7 for graphical interpretation
        c_prime = c_prime_over_c * c_w_flap;

        % (G-4)
        theta_f_prime = acos(2*c_f/c_prime-1);

        % (G-3)
        alpha_delta_prime = 1-(theta_f_prime-sin(theta_f_prime))/pi;

        % (G-9)
        DELTA1_cl0_prime = 2*pi * eta_delta_forward * alpha_delta_prime...
            * delta_fF;

        % (G-8) Change in cl at zero angle of attack
        DELTA1_cl0 = DELTA1_cl0_prime * c_prime_over_c + CL0 * ...
            (c_prime_over_c - 1);



        %calculate DELTA2_cl0 according to the method described near
        % (G-11):
        DELTA2_cl0_prime = 2 * pi * eta_delta_aux * alpha_delta_prime * ...
            delta_fA;

        % (G-8) Change in cl at zero angle of attack
        DELTA2_cl0 = DELTA2_cl0_prime * c_prime_over_c + CL0 * ...
            (c_prime_over_c - 1);

        % Summing the two components to obtain the total change in cl at
        % zero angle of attack
        DELTA_f_cl0 = DELTA1_cl0 + DELTA2_cl0;


        % Calculate the average flap effectiveness of the flap combination.
        % Very rough approximation: Average of the forward and the
        % auxiliary flap
        eta_delta = (eta_delta_forward + eta_delta_aux) / 2;
    end
end


% In further calculations alpha_delta is needed. However, for some
% flaptypes this parameter was called alpha_delta_prime, the next condition
% makes sure that in such a case the value is outputted as alpha_delta.
if exist('alpha_delta','var') == 0
    alpha_delta = alpha_delta_prime;
end


% Saving the change in cl at zero angle of attack due to flap deployment
% into txt-file.
fid = fopen([foldername,'/DELTA_f_cl0.txt'],'wt');
fprintf(fid,'%d\n',DELTA_f_cl0);
fclose(fid);


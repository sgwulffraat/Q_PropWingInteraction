%**************************************************************************
% calc_DELTA_f_CD_trim calculates the change in trim drag due to flap
% deflection.
% Based on section G-4.3 of Torenbeek's Synthesis of Subsonic Airplane
% Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function [DELTA_f_CD_trim] = calc_DELTA_f_CD_trim(LAMBDA_ht, ...
    DELTA_f_Cm025, Cm_ac, A_ht, l_ht, c_mac, S_ht, S_w, foldername)

%(G-54), The oswald factor of the horizontal tailplane
e_ht = 1 - 0.25 / (cos(LAMBDA_ht) ^2);


%(G-53), Change in trim drag due to flap deflection
DELTA_f_CD_trim = (DELTA_f_Cm025 .* (DELTA_f_Cm025 + 2 * Cm_ac)) / ...
    (pi * A_ht * e_ht * (l_ht / c_mac) ^2 * S_ht / S_w);


% Saving the change in trim drag coefficient due to flap deflection into a
% txt-file.
fid = fopen([foldername, '/DELTA_f_CD_trim.txt'] ,'wt');
fprintf(fid, '%d\n', DELTA_f_CD_trim );
fclose(fid);
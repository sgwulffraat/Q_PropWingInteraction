%**************************************************************************
% calc_DELTA_s_CD_P calculates the change in friction drag due to
% deployment of the slats.
% Based on section G-5.4 of Torenbeek's Synthesis of Subsonic Airplane
% Design.
%
% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function DELTA_s_CD_P = calc_DELTA_s_CD_P(slat, CDp, S_ws, S_w, c_s, ...
    c_w, LAMBDA_w, foldername)

if slat == 1
    % Only if the slats are depoloyed.
    
    % (G-62), Drag due to leadingedge devices. 
    DELTA_s_CD_P = CDp .* (S_ws / S_w) * (c_s / c_w) * cos(LAMBDA_w);

else
    % Construct a vector full of zeros when the slats are not depoloyed.
    DELTA_s_CD_P=zeros(size(CDp));
     
end


% Saving the the change in friction drag due to deployment of the slats
% into txt-file.
fid = fopen([foldername, '/DELTA_s_CD_P.txt'], 'wt');
fprintf(fid, '%d\n', DELTA_s_CD_P);
fclose(fid);
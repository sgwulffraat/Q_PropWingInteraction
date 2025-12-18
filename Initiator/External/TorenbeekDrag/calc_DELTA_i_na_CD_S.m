%**************************************************************************
% calc_DELTA_i_na_CD_S calculates the change in drag due to interferance
% between the nacelles and the airframe.
% Based on section F-4.3 of Torenbeek's Synthesis of Subsonic Airplane
% Design.

% Author:   Maarten Warmenhoven
% Date:     November 2011
%**************************************************************************

function DELTA_i_na_CD_S = calc_DELTA_i_na_CD_S(Ne_prop, Ne_jet, Ne_fan,...
    d_n_eff_prop, w_low, w_high, e_mount, BPR, CD_S_e_p)

%**************************************************************************
% F-4.3 Nacelle-airfame
%**************************************************************************

% For prop engines.
if Ne_prop ~= 0

    % Frontal area of the nacelle, circular approximation.
    A_frontal_nacelle = (pi/4) * d_n_eff_prop;


    % F-70, change in drag area caused by the local change in wing lift due
    % to the nacelle
    DELTA_i_na_CD_S = (0.004 * w_low + 0.008 * w_high) * ...
        A_frontal_nacelle * Ne_prop;


    % For turbofan and turbojet engines.
elseif (Ne_jet+Ne_fan) ~= 0
    
    % Under wing mounted engines, stated in section F-4.3. b.
    if e_mount == 1
        
        % Assuming classification of 'low' and 'high' Bypass Ratios:
        BPRlow = 0;
        BPRhigh = 6;
        factor = interp1([BPRlow,BPRhigh],[0.20,-0.05],BPR,'linear',-5);
        
        DELTA_i_na_CD_S = factor*CD_S_e_p;

        % Fuselage mounted engines, stated in section F-4.3. b.
    elseif e_mount == 2

        DELTA_i_na_CD_S = 0.5*CD_S_e_p;

    end

end


% Saving the change in drag due to interferance between the nacelles and
% the airframe into txt-file.
% fid = fopen([foldername,'/DELTA_i_na_CD_S.txt'],'wt');
% fprintf(fid,'%d\n',DELTA_i_na_CD_S);
% fclose(fid);
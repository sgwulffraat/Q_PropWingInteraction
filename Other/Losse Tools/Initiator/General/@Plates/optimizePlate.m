%% Function to optimize a plate under shear loading
% In this function a plate defined in the plates structure is optimized to
% cope with a given maximum shear load.

% input
% plates: structure with geometry and loading on all plates
% ip: entry in the plates structure to point out the plate to be optimized

% output
% plates: complete optimized geometry and weight of the plate is stored at
%         the appropriate entry of the plates structure

function [plate] = optimizePlate(plate)

% Create optimization workspace
load('Opt_Settings\opt_settings_plate.mat')

%% Define plate stuff
Ftot_limit = plate.Nxy_app;

% Calculate ultimate load with safety factor and limit load
b = abs(Ftot_limit)*1.5;
plate.Nxy_ult = b;

% Determine the equivalent rectangular plate
plate = Plates.getEquivalentRectangle_v2(plate,B_figures);
% Material properties
% Ply stiffnesses, thickness and density
plate.mat = [131e9 11.7e9 4.5e9 0.30 0.19e-3 1609];
plate.fKD = [fETW fBVID fMAT];
plate.strengths = [XT XC YT YC S].*fETW.*fBVID.*fMAT;
% Characteristic distance for Whitney-Nuismer analysis
plate.d0 = 1.02e-3;

% Lambda-value and factor for the shear buckling analysis with a free edge
plate.lambda_fe = 11/20;
plate.fact_fe = 4.25;

%% PART I: FIRST OPTIMIZATION LOOP
% In this part the plate is optimized using all D-sensitivities.

% Set boolean on whether a optimum design has been found for the while-loop
B_desfound = 0;
B_desfound2= 0;
B_desfound3= 0;
B_desfound4= 0;
B_desfound6= 0;
B_desfound7= 0;
B_desfound8= 0;

% Set initial laminate
layupshort0 = [45 90 0];
midply0 = NaN;
layup0 = Stringers.getLayup(layupshort0,midply0,'b','s');

% Rotate plate properties if the aspect ratio is smaller than 0.5
if plate.aob < 0.5
    B_rot = 1; % boolean on whether the plate has been rotated for analysis
    plate.a = plate.b;
    plate.b = plate.aob*plate.b;
    plate.aob = plate.a/plate.b;
else
    B_rot = 0;
end

% Give the plate the initial laminate
plate.layupshort = layupshort0;
plate.midply = midply0;
plate.layup = layup0;
previous_length = length(layup0);
previous_layup = NaN;
counter = 0;
B_D22sens = 0;

% Set layups for other load cases to empty
layupshort1 = layupshort0;
midply1 = midply0;
layup1 = layup0;
layupshort2 = [];
midply2 = [];
layup2 = [];
layupshort3 = [];
midply3 = [];
layup3 = [];
layupshort4 = [];
midply4 = [];
layup4 = [];
layupshort1nm = [];
midply1nm = [];
layup1nm = [];

while B_desfound == 0

    % Analyze all the plates with different layups
    % Analyze the plate from the buckling/strength considerations
    plate.layupshort = layupshort1;
    plate.midply = midply1;
    plate.layup = layup1;
    [MOS_buckling1 MOS_strength1 Dsens1 t1 ABD1 abd1 Q1] = ...
                                                       Plates.analyzePlate(plate);
    
    % If a midply laminate exists then analyze this one and if it
    % meets the criteria then store it and keep it unchanged.
    if ~isempty(layupshort2) 
        B_des2 = 1;
        plate.layupshort = layupshort2;
        plate.midply = midply2;
        plate.layup = layup2;
        [MOS_buckling2 MOS_strength2 Dsens2 t2 ABD2 abd2 Q2] = ...
                                                       Plates.analyzePlate(plate);
        if MOS_buckling2 <= 0 && MOS_strength2 <= 0
            B_desfound2 = 1;
        else
            B_desfound2 = 0;
        end
    else
        B_des2 = 0;
    end
    
    % If a single ply added laminate exists then analyze this one and if it
    % meets the criteria then store it and keep it unchanged.
    if ~isempty(layupshort3)
        B_des3 = 1;
        plate.layupshort = layupshort3;
        plate.midply = midply3;
        plate.layup = layup3;
        [MOS_buckling3 MOS_strength3 Dsens3 t3 ABD3 abd3 Q3] = ...
                                                       Plates.analyzePlate(plate);
        if MOS_buckling3 <= 0 && MOS_strength3 <= 0
            B_desfound3 = 1;
        else
            B_desfound3 = 0;
        end
    else
        B_des3 = 0;
    end
    
    % If a single ply + midply added laminate exists then analyze this one 
    % and if it meets the criteria then store it and keep it unchanged.
    if ~isempty(layupshort4)
        B_des4 = 1;
        plate.layupshort = layupshort4;
        plate.midply = midply4;
        plate.layup = layup4;
        [MOS_buckling4 MOS_strength4 Dsens4 t4 ABD4 abd4 Q4] = ...
                                                       Plates.analyzePlate(plate);
        if MOS_buckling4 <= 0 && MOS_strength4 <= 0
            B_desfound4 = 1;
        else
            B_desfound4 = 0;
        end                                           
    else
        B_des4 = 0;
    end
    
    % If the current laminate has a midply and it meets the requirements
    % then try to remove the midply and analyze this option.
    if ~isnan(midply1)
        [layupshort1nm midply1nm layup1nm] = ...
          Plates.addPly_removemidply(layupshort1,midply1,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        if ~isempty(layupshort1nm)
            plate.layupshort = layupshort1nm;
            plate.midply = midply1nm;
            plate.layup = layup1nm;
            [MOS_buckling1nm MOS_strength1nm Dsens1nm t1nm ABD1nm ...
                                        abd1nm Q1nm] = Plates.analyzePlate(plate);
            % If this option meets the criteria then set it as the
            % layupshort1, midply1 and layup1
            if MOS_buckling1nm <= 0 && MOS_strength1nm <= 0
                layupshort1 = layupshort1nm;
                midply1 = midply1nm;
                layup1 = layup1nm;
                MOS_buckling1 = MOS_buckling1nm;
                MOS_strength1 = MOS_strength1nm;
                Dsens1 = Dsens1nm;
                t1 = t1nm;
                ABD1 = ABD1nm;
                abd1 = abd1nm;
                Q1 = Q1nm;
            end              
        end
    end
    
    % Now check whether the normal design meets the requirements
    if B_desfound == 0 && MOS_buckling1 <= 0 && MOS_strength1 <= 0
        B_desfound = 1;
        plate.layupshort = layupshort1;
        plate.midply = midply1;
        plate.layup = layup1;
        plate.t = t1;
        plate.Dsens = Dsens1;
        plate.MOS_buckling = MOS_buckling1;
        plate.MOS_strength = MOS_strength1;
        plate.ABD = ABD1;
        plate.abd = abd1;
        plate.Q = Q1;
    end
    
    % Now check whether one of the 'alternative' designs (layup2,layup3,
    % layup4) meets the requirements on buckling and strength while being 
    % thinner than the 'normal' design (layup1). And if one of the 
    % alternative designs is ok then set B_des_found to 1 and store this 
    % design.
    if B_des2 == 1 && B_desfound2 == 1 && t2 < t1 && ...
            ((B_desfound3 == 1 && t3 >= t2) || B_desfound3 == 0) && ...
            ((B_desfound4 == 1 && t4 >= t2) || B_desfound4 == 0)
        B_desfound = 1;
        plate.layupshort = layupshort2;
        plate.midply = midply2;
        plate.layup = layup2;
        plate.t = t2;
        plate.Dsens = Dsens2;
        plate.MOS_buckling = MOS_buckling2;
        plate.MOS_strength = MOS_strength2;
        plate.ABD = ABD2;
        plate.abd = abd2;
        plate.Q = Q2;
    elseif B_des3 == 1 && B_desfound3 == 1 && t3 < t1 && ...
            ((B_desfound2 == 1 && t2 >= t3) || B_desfound2 == 0) && ...
            ((B_desfound4 == 1 && t4 >= t2) || B_desfound4 == 0)
        B_desfound = 1;
        plate.layupshort = layupshort3;
        plate.midply = midply3;
        plate.layup = layup3;
        plate.t = t3;
        plate.Dsens = Dsens3;
        plate.MOS_buckling = MOS_buckling3;
        plate.MOS_strength = MOS_strength3;
        plate.ABD = ABD3;
        plate.abd = abd3;
        plate.Q = Q3;
    elseif B_des4 == 1 && B_desfound4 == 1 && t4 < t1 && ...
            ((B_desfound2 == 1 && t2 >= t4) || B_desfound2 == 0) && ...
            ((B_desfound3 == 1 && t3 >= t4) || B_desfound3 == 0)
        B_desfound = 1;
        plate.layupshort = layupshort4;
        plate.midply = midply4;
        plate.layup = layup4;
        plate.t = t4;
        plate.Dsens = Dsens4;
        plate.MOS_buckling = MOS_buckling4;
        plate.MOS_strength = MOS_strength4;
        plate.ABD = ABD4;
        plate.abd = abd4;
        plate.Q = Q4;        
    end
    
    % If no design has been found yet and the laminate did not have a 
    % midply, then try to add a midply to the laminate to see if such a
    % design would already suffice in the next loop.
    if B_desfound == 0 && B_desfound2 == 0 && isnan(midply1)
        [layupshort2 midply2 layup2] = ...
          Plates.addPly_midply(layupshort1,midply1,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    end
    
    % If no design has been found yet then try to add a zero or ninety ply 
    % (both are added from the inside to the outside) to the
    % previous laminate and check whether this laminate would already meet
    % the desired criteria with less thickness in the next loop.
    if B_desfound == 0 && B_desfound3 == 0
        [layupshort3 midply3 layup3] = ...
          Plates.addPly_insymmpart(layupshort1,midply1,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    end
    
    % If no design has been found yet then try to add a zero or ninety ply 
    % (both are added from inside to the outside) 
    % together with a midply to the previous laminate and check whether 
    % this laminate would already meet the desired criteria with less 
    % thickness in the next loop.
    if B_desfound == 0 && B_desfound4 == 0
        [layupshort4 midply4 layup4] = ...
          Plates.addPly_symmandmid(layupshort1,midply1,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    end
    
    % If no design has been found yet then add/replace plies in the
    % laminate according to margins of safety found and the D-term 
    % sensitivity of the lay-up/AR combination
    if MOS_buckling1 > 0 && MOS_buckling1 > MOS_strength1 ...
                                                         && B_desfound == 0
        if strcmp(Dsens1,'D66')
            [layupshort1 midply1 layup1] = ...
          Plates.addPly_D66opt(layupshort1,midply1,plate.mat(5),...
                         perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        elseif strcmp(Dsens1,'D22')
            B_D22sens = 1;
            [layupshort1 midply1 layup1] = ...
          Plates.addPly_D22opt(layupshort1,midply1,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        else
            fprintf('Warning! Optimization of laminate stopped.\n')
            fprintf('The laminate has a %s-sensitivity for shear buckling!\n', plate.Dsens)
            return
        end
    elseif MOS_strength1 > 0 && B_desfound == 0
        [layupshort1 midply1 layup1] = ...
          Plates.addPly_NxyStrength(layupshort1,midply1,plate.mat(5),...
                             perc10Rule,maxtplystacks,Bcrip,B45outside,...
                                                                    Bfast);
    end
    
    % Perform a check on the total amount of plies and the angles of the 
    % laminate to see if the optimization did not get stuck due to changing
    % D-term sensitivity
    if length(layup1) == previous_length && B_desfound == 0
        counter = counter + 1;
        % Store all layups of the same length
        previous_layups(counter,:) = previous_layup;
        B_addthickness = 0;
        for l=1:size(previous_layups,1)
            layup_check = ...
                  (sum(previous_layups(l,:) == layup1) == length(layup1));
            if layup_check == 1
                B_addthickness = 1;
            end
        end
        % Add thickness to the laminate if the optimizer got stuck
        if B_addthickness
            if MOS_buckling1 > 0 && MOS_buckling1 > MOS_strength1
                if strcmp(Dsens1,'D66')
                    [layupshort1 midply1 layup1] = ...
                  Plates.addPly_D66adj(layupshort1,midply1,plate.mat(5),...
                                 perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
                elseif strcmp(Dsens1,'D22')
                    B_D22sens = 1;
                    [layupshort1 midply1 layup1] = ...
                  Plates.addPly_D22adj(layupshort1,midply1,plate.mat(5),...
                                  perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
                else
            fprintf('Warning! Optimization of laminate stopped.\n')
            fprintf('The laminate has a %s-sensitivity for shear buckling!\n', Dsens1)
                    return
                end
            elseif MOS_strength1 > 0
                [layupshort1 midply1 layup1] = ...
                 Plates.addPly_adjNxyStrength(layupshort1,midply1,plate.mat(5),...
                                     perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
            end

        end
    end
    
    % Reset counter for layup check
    if length(layup1) > previous_length
        counter = 0;
        previous_layups = [];
    end
    
    % Store length and angles of the laminate for check
    previous_length = length(layup1);
    previous_layup = layup1;
end

% Rotate back the plate properties if the plate has been rotated before
% the optimization was performed
if B_desfound == 1 && B_rot == 1
    [plate.layupshort plate.midply plate.layup] = ...
                                     Plates.rotateLayup(plate.layupshort,plate.midply);
    plate.a = plate.b;
    plate.b = plate.aob*plate.b;
    plate.aob = plate.a/plate.b;
end

% Compute the weight of the plate
plate.weight = plate.area*plate.t*plate.mat(6);

% Store optimized plate in plates structure
plate.Nxy_ult = plate.Nxy_ult;
plate.a = plate.a;
plate.b = plate.b;
plate.aob = plate.aob;
plate.area_eq = plate.area_eq;
plate.mat = plate.mat;
plate.fKD = plate.fKD;
plate.strengths = plate.strengths;
plate.layupshort = plate.layupshort;
plate.midply = plate.midply;
plate.layup = plate.layup;
plate.ABD = plate.ABD;
plate.abd = plate.abd;
plate.t = plate.t;
plate.Q = plate.Q;
plate.Nxy_buc = (plate.MOS_buckling+1)*plate.Nxy_ult;
plate.Nxy_str = (plate.MOS_strength+1)*plate.Nxy_ult;
plate.MOS_buckling = plate.MOS_buckling;
plate.MOS_strength = plate.MOS_strength;
plate.weight = plate.weight;
plate.web_b = NaN;
plate.web_t = NaN;
plate.web_layupshort = NaN;
plate.web_midply = NaN;
plate.web_layup = NaN;
plate.web_weight = 0;

%% PART II: Second optimization loop
% If the design has been D22 sensitive then also redo the analysis using 
% only the D66-sensitive ply addition and ply adding for strength and check
% which design will be thinner.

% If-statement to assess D22-sensitivity of previously found design.
if B_D22sens == 1
    % Set boolean on whether a optimum design has been found for the 
    % while-loop
    B_desfound = 0;
    counter = 0;
    previous_length = length(layup0);
    previous_layup = NaN;

    % Rotate plate properties if the aspect ratio is smaller than 0.5
    if plate.aob < 0.5
        B_rot = 1; % boolean on whether the plate has been rotated for 
                   % analysis
        plate.a = plate.b;
        plate.b = plate.aob*plate.b;
        plate.aob = plate.a/plate.b;
    else
        B_rot = 0;
    end
    
    % Set layups for other load cases to empty
    layupshort5 = layupshort0;
    midply5 = midply0;
    layup5 = layup0;
    layupshort6 = [];
    midply6 = [];
    layup6 = [];
    layupshort7 = [];
    midply7 = [];
    layup7 = [];
    layupshort8 = [];
    midply8 = [];
    layup8 = [];

    while B_desfound == 0

        % Analyze all the plates with different layups
        % Analyze the plate from the buckling/strength considerations
        plate.layupshort = layupshort5;
        plate.midply = midply5;
        plate.layup = layup5;
        [MOS_buckling5 MOS_strength5 Dsens5 t5 ABD5 abd5 Q5] = ...
                                                       Plates.analyzePlate(plate);

        % If a midply laminate exists then analyze this one
        if ~isempty(layupshort6)
            B_des6 = 1;
            plate.layupshort = layupshort6;
            plate.midply = midply6;
            plate.layup = layup6;
            [MOS_buckling6 MOS_strength6 Dsens6 t6 ABD6 abd6 Q6] = ...
                                                       Plates.analyzePlate(plate);
            if MOS_buckling6 <= 0 && MOS_strength6 <= 0
                B_desfound6 = 1;
            else
                B_desfound6 = 0;
            end
        else
            B_des6 = 0;
        end
        
        % If a single ply added laminate exists then analyze this one
        if ~isempty(layupshort7)
            B_des7 = 1;
            plate.layupshort = layupshort7;
            plate.midply = midply7;
            plate.layup = layup7;
            [MOS_buckling7 MOS_strength7 Dsens7 t7 ABD7 abd7 Q7] = ...
                                                       Plates.analyzePlate(plate);
            if MOS_buckling7 <= 0 && MOS_strength7 <= 0
                B_desfound7 = 1;
            else
                B_desfound7 = 0;
            end
        else
            B_des7 = 0;
        end
        
        % If a single ply + midply added laminate exists then analyze this one
        if ~isempty(layupshort8)
            B_des8 = 1;
            plate.layupshort = layupshort8;
            plate.midply = midply8;
            plate.layup = layup8;
            [MOS_buckling8 MOS_strength8 Dsens8 t8 ABD8 abd8 Q8] = ...
                                                           Plates.analyzePlate(plate);
            if MOS_buckling8 <= 0 && MOS_strength8 <= 0
                B_desfound8 = 1;
            else
                B_desfound8 = 0;
            end        
        else
            B_des8 = 0;
        end
        
        % If the current laminate has a midply then try to remove it and
        % analyze this option.
        if ~isnan(midply1)
            [layupshort5nm midply5nm layup5nm] = ...
              Plates.addPly_removemidply(layupshort5,midply5,plate.mat(5),...
                              perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
            if ~isempty(layupshort5nm)
                plate.layupshort = layupshort5nm;
                plate.midply = midply5nm;
                plate.layup = layup5nm;
                [MOS_buckling5nm MOS_strength5nm Dsens5nm t5nm ABD5nm ...
                                            abd5nm Q5nm] = Plates.analyzePlate(plate);
                % If this option meets the criteria then set it as the
                % layupshort1, midply1 and layup1
                if MOS_buckling5nm <= 0 && MOS_strength5nm <= 0
                    layupshort5 = layupshort5nm;
                    midply5 = midply5nm;
                    layup5 = layup5nm;
                    MOS_buckling5 = MOS_buckling5nm;
                    MOS_strength5 = MOS_strength5nm;
                    Dsens5 = Dsens5nm;
                    t5 = t5nm;
                    ABD5 = ABD5nm;
                    abd5 = abd5nm;
                    Q5 = Q5nm;
                end              
            end
        end

        % Now check whether the normal design meets the requirements
        if B_desfound == 0 && MOS_buckling5 <= 0 && MOS_strength5 <= 0
            B_desfound = 1;
            plate.layupshort = layupshort5;
            plate.midply = midply5;
            plate.layup = layup5;
            plate.t = t5;
            plate.Dsens = Dsens5;
            plate.MOS_buckling = MOS_buckling5;
            plate.MOS_strength = MOS_strength5;
            plate.ABD = ABD5;
            plate.abd = abd5;
            plate.Q = Q5;
        end

        % Now check whether one of the 'alternative' designs (layup2,layup3) 
        % meet the requirements on buckling and strength while being thinner
        % than the 'normal' design (layup1). And if one of the alternative
        % designs is ok then set B_des_found to 1 and store this design.
        if B_des6 == 1 && B_desfound6 == 1 && t6 < t5 && ...
            ((B_desfound3 == 1 && t7 >= t6) || B_desfound7 == 0) && ...
            ((B_desfound8 == 1 && t8 >= t6) || B_desfound8 == 0)
            B_desfound = 1;
            plate.layupshort = layupshort6;
            plate.midply = midply6;
            plate.layup = layup6;
            plate.t = t6;
            plate.Dsens = Dsens6;
            plate.MOS_buckling = MOS_buckling6;
            plate.MOS_strength = MOS_strength6;
            plate.ABD = ABD6;
            plate.abd = abd6;
            plate.Q = Q6;
        elseif B_des7 == 1 && B_desfound7 == 1 && t7 < t5 && ...
            ((B_desfound6 == 1 && t6 >= t7) || B_desfound6 == 0) && ...
            ((B_desfound8 == 1 && t8 >= t7) || B_desfound8 == 0)
            B_desfound = 1;
            plate.layupshort = layupshort7;
            plate.midply = midply7;
            plate.layup = layup7;
            plate.t = t7;
            plate.Dsens = Dsens7;
            plate.MOS_buckling = MOS_buckling7;
            plate.MOS_strength = MOS_strength7;
            plate.ABD = ABD7;
            plate.abd = abd7;
            plate.Q = Q7;
        elseif B_des8 == 1 && B_desfound8 == 1 && t8 < t5 && ...
            ((B_desfound6 == 1 && t6 >= t8) || B_desfound6 == 0) && ...
            ((B_desfound7 == 1 && t7 >= t8) || B_desfound7 == 0)
            B_desfound = 1;
            plate.layupshort = layupshort8;
            plate.midply = midply8;
            plate.layup = layup8;
            plate.t = t8;
            plate.Dsens = Dsens8;
            plate.MOS_buckling = MOS_buckling8;
            plate.MOS_strength = MOS_strength8;
            plate.ABD = ABD8;
            plate.abd = abd8;
            plate.Q = Q8;             
        end
        
        % If no design has been found yet and the laminate did not have a 
        % midply, then try to add a midply to the laminate to see if such a
        % design would already suffice in the next loop.
        if B_desfound == 0 && isnan(midply5) && B_desfound6 == 0
            [layupshort6 midply6 layup6] = ...
              Plates.addPly_midply(layupshort5,midply5,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        end

        % If no design has been found yet then try to add a zero or ninety 
        % ply (zero is added from inside out and the ninety from outside 
        % in) to the previous laminate and check whether this laminate 
        % would already meet the desired criteria with less thickness in 
        % the next loop.
        if B_desfound == 0 && B_desfound7 == 0
            [layupshort7 midply7 layup7] = ...
              Plates.addPly_insymmpart(layupshort5,midply5,plate.mat(5),...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        end

        % If no design has been found yet then try to add a zero or ninety ply 
        % (both are added from inside to the outside) 
        % together with a midply to the previous laminate and check whether 
        % this laminate would already meet the desired criteria with less 
        % thickness in the next loop.
        if B_desfound == 0 && B_desfound8 == 0
            [layupshort8 midply8 layup8] = ...
              Plates.addPly_symmandmid(layupshort1,midply1,plate.mat(5),...
                              perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        end
        
        % If no design has been found yet then add/replace plies in the
        % laminate according to margins of safety found and the D-term 
        % sensitivity of the lay-up/AR combination
        if MOS_buckling5 > 0 && MOS_buckling5 > MOS_strength5 && ...
                                                            B_desfound == 0
            [layupshort5 midply5 layup5] = ...
              Plates.addPly_D66opt(layupshort5,midply5,plate.mat(5),...
                            perc10Rule,maxtplystacks,Bcrip,B45outside,...
                                                                    Bfast);
        elseif MOS_strength5 > 0 && B_desfound == 0
            [layupshort5 midply5 layup5] = ...
              Plates.addPly_NxyStrength(layupshort5,midply5,plate.mat(5),...
                                 perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
        end

        % Perform a check on the total amount of plies and the angles of 
        % the laminate to see if the optimization did not get stuck due to 
        % changing D-term sensitivity
        if length(layup5) == previous_length && B_desfound == 0
            counter = counter + 1;
            % Store all layups of the same length
            previous_layups(counter,:) = previous_layup;
            B_addthickness = 0;
            for l=1:size(previous_layups,1)
                layup_check = ...
                   (sum(previous_layups(l,:) == layup5) == length(layup5));
                if layup_check == 1
                    B_addthickness = 1;
                end
            end
            % Add thickness to the laminate if the optimizer got stuck
            if B_addthickness
                if MOS_buckling5 > 0 && MOS_buckling5 > MOS_strength5
                    [layupshort5 midply5 layup5] = ...
                     Plates.addPly_D66adj(layupshort5,midply5,plate.mat(5),...
                                   perc10Rule,maxtplystacks,Bcrip,...
                                                         B45outside,Bfast);
                elseif MOS_strength1 > 0
                    [layupshort5 midply5 layup5] = ...
                     Plates.addPly_adjNxyStrength(layupshort5,midply5,...
                                           plate.mat(5),perc10Rule,...
                                           maxtplystacks,Bcrip,...
                                           B45outside,Bfast);
                end

            end
        end

        % Reset counter for layup check
        if length(layup5) > previous_length
            counter = 0;
            previous_layups = [];
        end

        % Store length and angles of the laminate for check
        previous_length = length(layup5);
        previous_layup = layup5;
    end
    
% Rotate back the plate properties if the plate has been rotated before
% the optimization was performed
if B_desfound == 1 && B_rot == 1
    [plate.layupshort plate.midply plate.layup] = ...
                                     Plates.rotateLayup(plate.layupshort,plate.midply);
    plate.a = plate.b;
    plate.b = plate.aob*plate.b;
    plate.aob = plate.a/plate.b;
end

end

% If a thinner optimal design has been found then replace the already
% stored design for this one. Otherwise, keep the previously found design.
if plate.t < plate.t
    % Compute the weight of the plate
    plate.weight = plate.area*plate.t*plate.mat(6);

    % Store optimized plate in plates structure
    plate.Nxy_ult = plate.Nxy_ult;
    plate.a = plate.a;
    plate.b = plate.b;
    plate.aob = plate.aob;
    plate.area_eq = plate.area_eq;
    plate.mat = plate.mat;
    plate.fKD = plate.fKD;
    plate.strengths = plate.strengths;
    plate.layupshort = plate.layupshort;
    plate.midply = plate.midply;
    plate.layup = plate.layup;
    plate.ABD = plate.ABD;
    plate.abd = plate.abd;
    plate.t = plate.t;
    plate.Q = plate.Q;
    plate.Nxy_buc = (plate.MOS_buckling+1)*plate.Nxy_ult;
    plate.Nxy_str = (plate.MOS_strength+1)*plate.Nxy_ult;
    plate.MOS_buckling = plate.MOS_buckling;
    plate.MOS_strength = plate.MOS_strength;
    plate.weight = plate.weight;
    plate.web_b = NaN;
    plate.web_t = NaN;
    plate.web_layupshort = NaN;
    plate.web_midply = NaN;
    plate.web_layup = NaN;
    plate.web_weight = 0;
end

end
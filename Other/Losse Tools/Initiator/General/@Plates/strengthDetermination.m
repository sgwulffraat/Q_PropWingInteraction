%% Function to determine laminate strength
% In this function the strength of a laminate is determined.

% input
% plate.mat: material properties of the plate
% plate.strengths: strength properties of the plate
% plate.abd: abd-matrix of the plate
% plate.t: thickness of the plate
% Fratio: vector with the ratio between different applied loads

% output
% Fcr: vector with the critical load combination according to the ratio

function [Fcr] = strengthDetermination(plate,Fratio)

% Setttings for Newton-Raphson analysis
Fin = 100000;      % [N/m] initial guess
delta = 1e-0;        % [N/m] interval length for derivative
resDes = 1e-4;       % [-] desired residual => accuracy
count = 0;
res = 1;

% While-loop in which the strength is determined with a
% Newton-Raphson method
while ~(res >= 0 && res <= resDes)
    count = count + 1;
    
    %-% determine first residue (res1) %-% 
    F = Fin;
    Fana = Fratio.*F;
    
    % Perform strength analysis and determine first residue
    plyMOS = Plates.strengthCheck(plate,Fana);
    res1 = max(plyMOS)-1;
    
    %-% Determine second residue (res2) %-%
    F = Fin + delta;
    Fana = Fratio.*F;
    
    % Perform strength analysis and determine second residue
    plyMOS = Plates.strengthCheck(plate,Fana);
    res2 = max(plyMOS)-1;
    
    %-% Apply Newton-Raphson analysis for next step %-%
    % Compute derivative
    der = (res2 - res1)/delta;
    Fin = Fin - res1 / der;
    res = res1;
    
    % Prevent infinite loop
    if count > 1e5
        res = 0;
        display('Warning no convergence in strength determination.')
    end
    
end

% Perform a more computationally inefficient method for finding the root if
% the Newton-Raphson method found a negative Fin
if Fin < 0
    count2 = 50;
    Fin0 = 0;
    find_check = 0;
    while find_check == 0
        count2 = count2-1;
        count3 = 0;
        Fins = Fin0:1*10^(count2-1):Fin0+1*10^(count2);
        flip_loc = 0;
        while flip_loc == 0
            count3 = count3+1;
            Fana_l = Fratio.*Fins(count3);
            Fana_r = Fratio.*Fins(count3+1);
            plyMOS_l = Plates.strengthCheck(plate,Fana_l);
            plyMOS_r = Plates.strengthCheck(plate,Fana_r);
            val_l = max(plyMOS_l)-1;
            val_r = max(plyMOS_r)-1;
            if val_l < 0 && val_r >= 0
                Fin0 = Fins(count3);
                flip_loc = 1;
            end
        end
        if count2 < -5
            Fin = Fin0;
            find_check = 1;
        end
    end
end

% Compute the critical load vector
Fcr = Fin.*Fratio;

end
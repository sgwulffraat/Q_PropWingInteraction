%% Function to analyze plate under shear
% In this function a rectangular plate is analyzed to see if it meets
% requirements on shear buckling and shear strength.

% input
% plate: structure with plate geometry
%      .layup
%      .mat

% output
% MOS_buckling: margin of safety for buckling
% MOS_strength: margin of safety for strength
% Dsens: D-term sensitivity to shear buckling
% t: thickness of the plate
% ABD: ABD-matrix of the plate layup
% abd: compliance matrix of the plate layup
% Q: Q-matrices of the plate layup

function [MOS_buckling MOS_strength Dsens t ABD abd Q]= analyzePlate(plate)

% Perform CLPT analysis
[plate.ABD plate.abd plate.t plate.Q] = ...
                             Stringers.CLPTsymmetric(plate.layup,plate.mat);
t = plate.t;
ABD = plate.ABD;
abd = plate.abd;
Q = plate.Q;

% Determine the buckling strength of the plate
if sum(isnan(plate.cutout)) > 0
    % Determine the buckling strength of the plate if there is no cut-out
    plate.Nxy_buc = Plates.getShearBuckLoad_exa(plate);
else
    [Bcentercutout free_edge ss_edge B_rot] = analyzeCutoutLocation(plate);
    % Determine the buckling strenght of the plate with a cut-out
    if Bcentercutout == 1
        doverb = (max([plate.cutout(3) plate.cutout(4)])*2)/...
                                                    min([plate.a plate.b]);
        lambda = getLambda(doverb);
        plate.Nxy_buc = getShearBuckLoad_ESDU(plate,lambda);
    else
        % Rotate the layup if necessary
        if B_rot == 1
            [~,~,layup_fe] = rotateLayup(plate.layupshort,plate.midply);
        else
            layup_fe = plate.layup;
        end
        % Perform shear buckling analysis of a plate with a free edge  
        plate.Nxy_buc = getShearBuckLoad_freeEdge_v2(layup_fe,plate.mat,...
                                                      ss_edge,free_edge,...
                                                        plate.lambda_fe,...
                                                            plate.fact_fe); 
    end
end

% Determine the shear strength of the plate
Fratio = [0 0 1 0 0 0]';
F_cr = Plates.strengthDetermination(plate,Fratio);
plate.Nxy_str = F_cr(3);

% Determine whether the plate fails in buckling or strength
MOS_buckling = plate.Nxy_ult/plate.Nxy_buc-1;
MOS_strength = plate.Nxy_ult/plate.Nxy_str-1;
plate.MOS_buckling = MOS_buckling;
plate.MOS_strength = MOS_strength;

% Determine whether the plate is more sensitive to D22 or D66 for shear
% buckling improvement
Dsens = Plates.determineCriticalDterm(plate);
plate.Dsens = Dsens;

end
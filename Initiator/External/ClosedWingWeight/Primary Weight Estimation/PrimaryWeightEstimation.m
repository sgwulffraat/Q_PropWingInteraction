function [PrimaryWeight, BeamWeights, Booms, Skins, BoomsSeperate, SkinsSeperate] = PrimaryWeightEstimation(Input,Model)
% PrimaryWeightEstimation determines the primary weight of individual beam
% elements and the complete wing for the current model

% disp('Starting Primary Weight Estimation')
% tic

if strcmp(Model.CrossSection,'quad')
    BeamAreas = sum(Model.AAvg,2)+ (Model.tAvg(:,1)+Model.tAvg(:,3)).*Model.hAvg + (Model.tAvg(:,2)+Model.tAvg(:,4)).*Model.wAvg; % Compute the total cross-sectional area for each rectangular beam element
elseif strcmp(Model.CrossSection,'hex')
    Y = [zeros(length(Model.l),1) -Model.wAvg(:,2) -sum(Model.wAvg,2) ...
        -sum(Model.wAvg,2) -Model.wAvg(:,2) zeros(length(Model.l),1)]; % Define the local y coordinates of the hexagonal beam cross-section booms, see definitions
    Z = [Model.hAvg/2 -fliplr(Model.hAvg)/2]; % Define the local z coordinates of the hexagonal beam cross-section booms, see definitions
    lAvg = zeros(length(Model.l),6); % Initiate the skin length array
    lAvg(:,1) = sqrt((Y(:,1)-Y(:,6)).^2 + (Z(:,1)-Z(:,6)).^2); % Determine the length of first skin element in the hexagonal beam elements
    tAvg = Model.tAvg; % Define the skin thicknesses in the hexagonal beam cross-section
    for j = 2:6
        lAvg(:,j) = sqrt((Y(:,j)-Y(:,j-1)).^2 + (Z(:,j)-Z(:,j-1)).^2); % Determine the length of the skin elements in the hexagonal beam elements
    end
    BeamAreas = sum(Model.AAvg,2) + sum(lAvg.*tAvg,2); % Compute the total cross-sectional area for each hexagonal beam element
end

BeamWeights = Input.Variables.rho_material*BeamAreas.*Model.l; % Determine the weight of each beam element
BoomsSeperate = sum(Model.AAvg,2)*Input.Variables.rho_material;
Booms = sum(Model.AAvg,2);
Skins = (Model.tAvg(:,1)+Model.tAvg(:,3)).*Model.hAvg + (Model.tAvg(:,2)+Model.tAvg(:,4)).*Model.wAvg;
SkinsSeperate = (Model.tAvg(:,2)+Model.tAvg(:,4)).*Model.wAvg*Input.Variables.rho_material+...
    (Model.tAvg(:,1)+Model.tAvg(:,3)).*Model.hAvg*Input.Variables.rho_material;

Booms = sum(Input.Variables.rho_material*Booms.*Model.l);
Skins = sum(Input.Variables.rho_material*Skins.*Model.l);

PrimaryWeight = sum(BeamWeights); % Determine the total primary weight of one wing

% disp('Finished Primary Weight Estimation')
% toc
end



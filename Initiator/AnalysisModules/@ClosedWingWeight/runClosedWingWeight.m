function [out] = runClosedWingWeight(id)
%RUNClosedWingWeight Runs the ClosedWingWeight program for a wing

dir = strcat('External',filesep,'ClosedWingWeight',filesep);

cd(dir)

GeomFile = strcat(id,'_Geom'); % Specify geometry file name in cd/Input 
InputFile = strcat(id,'_Input'); % Specify input file name in cd/Input 
plotting = 0; % 1 for plotting on, 0 for plotting off
closing = 0; % Close all figures after a program run

% Plotting Properties
PlotProperties.FSlabel = 18;
PlotProperties.FSaxis = 12;
PlotProperties.LineWidth = 1.0;
PlotProperties.FSlegend = 17;
PlotProperties.Saving = 0; % 1 for saving plots to Figures folder, 0 for not saving

Input = PreProcessor(GeomFile,InputFile); % Run the preprocessor module, which interprets the data in the input and geometry files

Model = modelGenerator(Input); % Run the model generator module, which generates an initial beam element representation of the wing structure

if plotting == 1
    plotModelLayout(Model,PlotProperties); % Plot the geometric lay-out of the wing structure, if plotting is required
end

Loads = loadGenerator(Input); % Generate an aerodynamic loading case using AVL

Model = loadApplication(Input,Model,Loads); % Apply to the aerodynamic loads to the nodes of the structural beam model

Model = addFuelLoads(Input,Model); % Add the fuel loads to the model
%% Set easy dist.
% N = Input.Variables.N;
% Model.ExtForces(2,3) = 1.0762E4;
% Moment = -1E4;
% Model.ExtForces(1:N+1,3) = Model.ExtForces(2,3)*ones(N+1,1);
% % Model.ExtForces(1:20,3) = Model.ExtForces(20,3)*ones(20,1);
% % % Model.ExtForces(21:N+1,3) = Model.ExtForces(N-19,3)*zeros(N-19,1);
% t = linspace(-1,1,N+1);
% % Model.ExtForces(N+1:2*N+1,2) = Model.ExtForces(N+1,3)*zeros(N+1,1);
% Model.ExtForces(N+1:2*N+1,2) = Model.ExtForces(2,3).*t;
% Model.ExtForces(2*N+1:3*N+1,3) = ones(N+1,1)*Model.ExtForces(2,3);
% Model.ExtMoments(1:N*3+1,1:3) = zeros(N*3+1,3);
% Model.ExtMoments(1:N+1,2) = Moment*ones(N+1,1);
% Model.ExtMoments(2*N+1:3*N+1,2) = Moment*ones(N+1,1);
% % Model.ExtMoments(1:N+1,2) = Model.ExtMoments(N+1,2)*zeros(N+1,1);
% % Model.ExtMoments(41:61,2) = Model.ExtMoments(2,2)*zeros(21,1);
% % Model.ExtMoments(21:41,3) = zeros(21,1)*Model.ExtMoments(2,2);

if plotting == 1
    plotExternalLoads(Model,PlotProperties); % Plot the external aerodynamic loads acting on the beam elements, if plotting is required
end

Model.InitForces = Model.ExtForces;
Model.InitMoments = Model.ExtMoments;

% Stiffness loop
count_max = 200; % Specify the maximum number of iterations for the stiffness convergence loop
tol = 1e-6; % Specify the minimum relative convergence for the stiffness convergence loop
count = 0; % Initiate the interation counter

% disp('Starting stiffness loop')
tstiffness = tic;

plotterX = [];
plotterY = [];
plotterZ = [];
plotterZ2 = [];

PrimaryWeight = 0;
PrimaryWeightPrev = 1000;
while (abs((PrimaryWeight - PrimaryWeightPrev)/PrimaryWeight) > tol) && (count < count_max) % Continue the stiffness loop until convergence is achieved or the maximum number of iterations has occurred
    count = count + 1; % Increment the iteration counter by one
    
    if count ~= 1;
        PrimaryWeightPrev = PrimaryWeight;
        Model = addInertialLoads(Model,BeamWeights,Input);
    end
    
%     [Model, coef] = lineariseLoads(Model);
    
    Model = internalLoadsZOnly(Input,Model); % Determine the internal loads in all beam element cross-sections
        
    % Size all cross-sections in accordance with the internal loads and update the beam element model
    if strcmp(Model.CrossSection,'quad')
        [Model] = CrossSectionalSizing(Input,Model); 
    elseif strcmp(Model.CrossSection,'hex')
        [Model] = CrossSectionalSizingHex(Input,Model);
    end
    
    [PrimaryWeight, BeamWeights, booms, skins] = PrimaryWeightEstimation(Input,Model);
    
    plotterX = cat(1,plotterX,count);
    plotterY = cat(1,plotterY,booms);
    plotterZ = cat(1,plotterZ,skins);
    plotterZ2 = cat(1,plotterZ2,PrimaryWeight);
     
end

if plotting == 1
    figure
    plot(plotterX,plotterY)
    figure
    plot(plotterX,plotterZ)
    figure
    plot(plotterX,plotterZ2,'linewidth',PlotProperties.LineWidth)
    xlabel('Stiffness Iteration [-]','fontsize',PlotProperties.FSlabel)
    ylabel('Primary Weight [kg]','fontsize',PlotProperties.FSlabel)
    set(gca,'fontsize',PlotProperties.FSaxis)
    grid on
end

if count == count_max
    error('No convergence')
end      

telapsed = toc(tstiffness);
% disp(['Finished stiffness loop in ' num2str(count) ' iterations and ' num2str(telapsed) ' seconds'])

if plotting == 1
    plotInternalLoads(Model,PlotProperties); % Plot the internal loads on the beam element structure for the converged model, if plotting is necessary
end
  
if plotting == 1
    plotCrossSectionalDesign(Model,PlotProperties); % Plot the cross-sectional beam element designs of the converged model, if plotting is necessary
end

[PrimaryWeight, BeamWeights] = PrimaryWeightEstimation(Input,Model); % Estimate the weight of each individual beam and the total primary weight of the converged model

WeightFractions = [];
for i = 1:length(Model.Names)
    Beams = getSurfaceBeams(Model,Model.Names{i});
    WeightFractions = cat(1,WeightFractions,sum(BeamWeights(Beams))/sum(BeamWeights));
end

if plotting == 1
    if strcmp(Model.CrossSection,'quad')
        plotPrimaryWeightDistributionQuad(Model,BeamWeights,PlotProperties); % Plot the beam weight distribution, if plotting is necessary
    elseif strcmp(Model.CrossSection,'hex')
        plotPrimaryWeightDistributionHex(Model,BeamWeights,PlotProperties); % Plot the beam weight distribution, if plotting is necessary 
    end
end

SecondaryWeight = SecondaryWeightEstimation(Input,Model,PrimaryWeight); % Estimate the secondary weights of the wing structure

WingWeightTot = 2*(PrimaryWeight + SecondaryWeight); % Add the secondary and primary weights and multiply by two to take the mirrored wing into account

WingWeight = WingWeightTot*WeightFractions;

out = WingWeight;

disp(['Finished Wing Weight Estimation, Total Wing Weight is ' num2str(WingWeightTot) ' kg'])

if closing == 1
    close all % Close all figures if necessary
end

cd(strcat('..',filesep,'..'));

end
% Resize the propulsion system based on the an original Initiator
% converged controller file by changing the powr share and/or propeller
% diameters (dy/y)
% The resizing consists of 3 main parts:
%   1: Re-evalaute the component power loadings. This assumes the total
%   shaft power loading to remain constant
%   2: Re-evalaute the engine(motor) sizes based on the new power loadings.
%   This will yield the motor lenght, diameter and power. This method is
%   taken from estimateEngines in Class2Weightestimation in the Initiator.
%   3: Re-evalaute the engine weight with the new engine sizes and power.
%   This method is taken from getEngineWeight in Class2Weightestimation in the Initiator.

% Torenbeek is used as method

%% Load original design ans settings
function obj = resize_PropulsionSystem(obj, des)

    phi = des.phi;       % shaft power
    A_tot = des.A_tot;     % span fraction covered by distributed propulsion
    A_ratio = des.A_ratio;  %  span fraction covered by conventional propulsion

    %load original design
    %file_name = 'TP_tip_high_02_kink0_ATRairfoil';
    %file = sprintf('%s.mat', file_name);
    %C = load(file);
    %C = C.obj;

%     obj.Controller = C;
%     obj.Aircraft = C.Aircraft;
%     obj.ModuleInput = [];

    %% reset values TBD
    Wing = obj.Aircraft.findPart('MainWing');
    Engines = obj.Aircraft.findPart('Engine');
    noEngines = length(Engines);

    % Reset Engines weights
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine1 = [];
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine2 = [];
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine3 = [];
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine4 = [];

    %Reset Motor sizes
    for i=1:noEngines
        noMotors = length(Engines{1,i}.Motor);
        for j = 1:noMotors
            Engines{1,i}.Motor(j).Diameter =[];
            Engines{1,i}.Motor(j).Length = [];         % reset
    %        Engines{1,1}.Motor(1).Length = [];
        end
    end

    % Reset power loadings
        % reset after re-evaluating the power loading as the original WP is
        % required

    %% resize

    obj.Controller.Aircraft.Parts.Engine1.FanDiameter = 2*((A_tot/2*A_ratio)/pi)^0.5;
    obj.Controller.Aircraft.Parts.Engine2.FanDiameter = 2*((A_tot/2*A_ratio)/pi)^0.5;
    obj.Controller.Aircraft.Parts.Engine3.FanDiameter = 2*((A_tot/2*(1-A_ratio))/pi)^0.5;
    obj.Controller.Aircraft.Parts.Engine4.FanDiameter = 2*((A_tot/2*(1-A_ratio))/pi)^0.5;

    % re-evalaute power loading for components
    [WP_or, WP] = resize_ComponentPower(obj, phi); % original and new power loading values

    obj.Controller.Results.Class1Hybrid.HEPDesign.WPdes.minWS = []; %clear
    obj.Controller.Results.Class1Hybrid.ComponentWP = [];
    obj.Controller.Results.Class1Hybrid.HEPDesign.WPdes.minWS = WP; %set new values
    obj.Controller.Results.Class1Hybrid.ComponentWP.GT = WP.gt;
    obj.Controller.Results.Class1Hybrid.ComponentWP.EM1 = WP.EM1;
    obj.Controller.Results.Class1Hybrid.ComponentWP.EM2 = WP.EM2;
    obj.Controller.Results.Class1Hybrid.ComponentWP.bat = nan ;

    % re-evaluate motor sizes
    Engines = resize_EngineGeom(obj);

    % re-evaluate engine component weght
    engine_weights = resize_EngineWeight(obj);

    obj.Controller.Results.Class2WeightEstimation.Parts.Engine1 = engine_weights{1};
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine2 = engine_weights{2};
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine3 = engine_weights{3};
    obj.Controller.Results.Class2WeightEstimation.Parts.Engine4 = engine_weights{4};

    % re-evaluate hybrid electric items weight
    [results, wingGroup] = getHybridElectricItems(obj);
    obj.Controller.Results.Class2WeightEstimation.Parts.hybridElectWingCable = results.hybridElectWingCable;
    
%Class2WeightEstimation.sumStruct(obj.Controller.Results.Class2WeightEstimation.Parts.Engine1)



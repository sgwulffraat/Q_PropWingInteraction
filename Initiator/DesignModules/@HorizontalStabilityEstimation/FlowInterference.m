function [DECDA,DEHDA,Flow] = FlowInterference(obj,AircraftData,in)
%--------------------------------------------------------------------------
% This MATLAB script calculates the downwash gradient at the horizontal
% stabilizer location in case of a conventional or three-surface aircraft
% with the presence of high-lift devices at cruise conditions. Also the
% upwash gradient at the canard location is determined when a canard of
% three-surface aircraft is selected.
%
% Output: - DECDA = Upwash gradient at the canard location
%         - DEHDA = Downwash gradient at the tail location
%
% Written by: Quinten Jansen (2014)
% Modified by : MTH Brown (2015)
% Mofification: TJE Schouten (2017) included Flow Output for turboprop
%               Possibility to rename to FlowInterferenceProp
%--------------------------------------------------------------------------
Engine = obj.Aircraft.findPart('Engine');
Type   = Engine{1}.Type;

%MH: switched off, still a lot of hardcoding here and in other prop
%slipstream/downwash calculation. 
% if strcmp(Type,'TurboProp')
%     %% MODIFICATIONS
%     % AoA where downwash is calculated
%     %-% Set second angle of attack for the gradient other than zero
%     %   Angle could be zero in case the cruise condition is supplied as input
%     if in.alpha == 0
%        in.alpha = 5;
%     end
%     Input.Mach  = in.Vinf/in.Atm.SpeedOfSound;
% else %% Turbofan and Ducted Fans
    % Use default angle of attack for analysis
    in.alpha   = 5;
    Input.Mach = 0.5;
% end

% AoA where downwash is determined
AoA = [0 in.alpha];%in.alpha];
% two incidence angles used for root finding
IncTest = [-5 0];

%% clean AVL directory
AVLDir = strcat('External',filesep,'AVL',filesep);

delete([AVLDir AircraftData.RandomString '*.dat']);
delete([AVLDir AircraftData.RandomString '*.avl']);
delete([AVLDir AircraftData.RandomString '*.key']);
if ismac
    warning off;
    delete([AVLDir AircraftData.RandomString 'fort.6']);
    warning on;
end

%create a handle to AVLVLM, to access its methods and use customized
%input
AVLHandle = obj.Controller.getModuleHandle('AVLVLM');
AVLHandle.Data.FileId = AircraftData.RandomString;
% Create aircraft geometry input
MI.RunMode = 'CL';
obj.Controller.writeModuleInput('AVLVLM',MI)
[Input,~,controlList] = AVLHandle.createInput(AVLDir);

% Define the AVL input constraints
inputFile = [AircraftData.RandomString '_' Input.Name '.avl'];

deflections = zeros(1,length(controlList));

% loop for number of stabilizing sirfaces
for n = 1:AircraftData.nSurfaces
    % assign the correct sign to alpha and incidence angles dependent on the stabilising surfaces present
    if strcmp(obj.Aircraft.Type,'Conventional') || strcmp(obj.Aircraft.Type,'Bizjet')
        SurfaceIndex = 2;
        SurfaceName = 'HorizontalStabiliser';
        AlphaSign = 1;
        IncSign = 1;
    elseif strcmp(obj.Aircraft.Type,'Canard')
        SurfaceIndex = 2;
        SurfaceName = 'Canard';
        AlphaSign = -1;
        IncSign = -1;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface') && n == 1
        SurfaceIndex = 2;
        SurfaceName = 'Canard';
        AlphaSign = -1;
        IncSign = -1;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface') && n == 2
        SurfaceIndex = 3;
        SurfaceName = 'HorizontalStabiliser';
        AlphaSign = 1;
        IncSign = 1;
    elseif strcmp(obj.Aircraft.Type,'DUUC') 
        SurfaceIndex = 1;
        SurfaceName = 'DuctedFan';
        AlphaSign = 1;
        IncSign = 1;
    end

    
    % run  AVL for each alpha and incidence angle 
    for i = 1:length(AoA)
        for j = 1:length(IncTest)
            % Write the AVL input file
            Input.Surface(SurfaceIndex).Angle = IncTest(j);
            AVLHandle.writeInput(Input,AVLDir,inputFile);
            results = AVLHandle.runAVL('alpha',Input,AVLDir,inputFile,AoA(i),controlList,deflections,false);
            CLhRoot(i,j) = results.Surfaces.(SurfaceName).CL*2; % multiplied by 2 since CL is calculated with half the HT area in AVL strip forces
            Flow{i} = results;
            clear results
        end
        % fit for incidence and corresponding tail CL
        PolyCoefInc = polyfit(IncTest,CLhRoot(i,:),1);
        % Roots of the fit (incidence for CL_h = 0)
        IncCL0(i) = roots(PolyCoefInc);
        % Downwash angle        
        Epsilon(i) = AlphaSign*AoA(i) + IncSign*IncCL0(i);
        
    end
    % fit of AoA and corresponding downwash angle
    PolyCoefEps(n,:) = polyfit(AoA,Epsilon,1);

end

% Assign the gradient (slope of the linear fit of AoA and downwash)
if strcmp(obj.Aircraft.Type,'Conventional') ||...
   strcmp(obj.Aircraft.Type,'Bizjet')
   % no canard present so there will only be downwash on horiz tail
    DECDA = 0;
    DEHDA = PolyCoefEps(1,1);
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') 
    % both canard and horiz tail present (Canard analysed first)
    DECDA = PolyCoefEps(1,1);
    DEHDA = PolyCoefEps(2,1);
elseif    strcmp(obj.Aircraft.Type,'Canard') 
    % only a canard present
    DECDA = PolyCoefEps(1,1);
    DEHDA = 0;
elseif strcmp(obj.Aircraft.Type, 'DUUC')
    % no canard present so there will only be downwash on horiz tail
    DECDA = 0;
    DEHDA = PolyCoefEps(1,1);
end

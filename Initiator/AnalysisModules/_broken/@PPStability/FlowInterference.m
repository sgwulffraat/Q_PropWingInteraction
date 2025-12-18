function [DEHDA] = FlowInterference(obj)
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
% Recoded by: MFM Hoogreef (2015)
% Modified by : MTH Brown (2015)
%--------------------------------------------------------------------------

%% Modified 15-09-2015
% - Removed iterative downwash finding, replaced with root finding method
% - Output downwash function of alpha in ploynomial form:
%      Epsilon = a*alpha^2 + b*alpha + c
% - Derivative in form of 2*a*alpha + b gives downwash gradient (external code)
% - Separate polynomials for canard and horizontal tail resp
% clean AVL directory
AVLDir = strcat('External',filesep,'AVL',filesep);

% delete([AVLDir obj.AircraftData.RandomString '*.dat']);
% delete([AVLDir obj.AircraftData.RandomString '*.avl']);
% delete([AVLDir obj.AircraftData.RandomString '*.key']);
if ismac
    warning off;
    delete([AVLDir obj.AircraftData.RandomString 'fort.6']);
    warning on;
end

%create a handle to AVLVLM, to access its methods and use customized
%input
obj2 = obj.Controller.getModuleHandle('AVLVLM');
obj2.Data.FileId = randstr(10);
% Create aircraft geometry input
[Input,airfoilList,controlList] = obj2.createInput(AVLDir);
obj2.writeAirfoils(AVLDir,airfoilList);

% Define the AVL input constraints
inputFile = [obj2.Data.FileId '_' Input.Name '.avl'];

%% MODIFICATIONS
% AoA where downwash is calculated
AoA = [-2 2 8];
% two incidence angles used for root finding
IncTest = [-2 2];
% Zero elevator trim or control deflection
deflections = zeros(length(controlList));

% loop for number of stabilizing sirfaces
for n = 1:1;
    if strcmp(obj.Aircraft.Type,'Conventional') == 1
        SurfaceIndex = 2;
        SurfaceName = 'HorizontalStabiliser';
        AlphaSign = 1;
        IncSign = 1;
    elseif strcmp(obj.Aircraft.Type,'Canard') == 1
        SurfaceIndex = 2;
        SurfaceName = 'Canard';
        AlphaSign = -1;
        IncSign = -1;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 && n == 1
        SurfaceIndex = 2;
        SurfaceName = 'Canard';
        AlphaSign = -1;
        IncSign = -1;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 && n == 2
        SurfaceIndex = 3;
        SurfaceName = 'HorizontalStabiliser';
        AlphaSign = 1;
        IncSign = 1;
    elseif strcmp(obj.Aircraft.Type,'Prandtl') == 1 && n == 1
        SurfaceIndex = 3;
        SurfaceName = 'RearWing';
        AlphaSign = 1;
        IncSign = 1;
    end
    
    for i = 1:size(AoA,2)
        for j = 1:size(IncTest,2)
            % Write the AVL input file
            Input.Surface(SurfaceIndex).Angle = IncTest(j);
            obj2.writeInput(Input,AVLDir,inputFile);
            results = obj2.runAVLPrandtlTrim('horizontaltail',Input,AVLDir,inputFile,AoA(i),controlList,deflections,false);
            CLhRoot(j) = results.Surfaces.(SurfaceName).CL;
        end
        PolyCoefInc = polyfit(IncTest,CLhRoot,1);
        %     plot(IncTest,CLhRoot,'s-',[-2 -1 0 1 2],polyval(PolyCoef,[-2 -1 0 1 2]),'+-')
        IncCL0 = roots(PolyCoefInc);
        Epsilon(i) = AlphaSign*AoA(i) + IncSign*IncCL0;
        
%         %Testing
%         Input.Surface(SurfaceIndex).Angle = IncCL0;
%         obj2.writeInput(Input,AVLDir,inputFile);
%         Test = obj2.runAVL('horizontaltail',Input,AVLDir,inputFile,AoA(i),controlList,deflections,false);
%         if abs(Test.Surfaces.(SurfaceName).CL)>0.0000001
%             warning('CL0 not found')
%         end

    end
    PolyCoefEps(n,:) = polyfit(AoA,Epsilon,2);

end

% if obj.AircraftData.nSurfaces == 1
    DEHDA.Jet = PolyCoefEps(1,2);
    
    
% else
%     DECDA = PolyCoefEps(1,2);
%     DEHDA.Jet = PolyCoefEps(2,2);
% end

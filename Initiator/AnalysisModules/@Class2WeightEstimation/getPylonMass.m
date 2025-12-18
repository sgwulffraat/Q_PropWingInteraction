function [PylonResults] = getPylonMass(obj,PylonTipMass,MaxThrust)
%% Function Description
% This function performs a first crude weight estimation of the pylon,
% based on a simple structural analysis by using the idealized boom theory.

% Method: http://web.aeromech.usyd.edu.au//structures/acs1-p61.html

% -- Inputs --
% chord     Pylon chord length                                                  [m]
% Length     Pylon length (span)                                                [m]
% tmax      Maximum thickness of the pylon airfoil                              [%]
% Thrust    Thrust of the propulsion system at which the pylon will be          [N]
%           It is assumed that the thrust force acts at the end of the pylon
% PropMass  This is the mass of the propulsion system at the end of the pylon   [kg]

% -- Assumptions --
% 01. Wingbox has a symmetrical cross section
% 02. Only skins/beams, no stringers
% 03. Same material for all skins/beams
% 04. Booms take up all direct stresses
% 05. Plates take up all shear stressdisp('Determining pylon mass..tic

%% Optimization Set-Up

disp('Run: Pylon structural optimization running...')
tic

% Design Parameters
tskin   = [5.0      20.0]*1e-3;    % Skin thickness        [m]
tbeam   = [5.0      20.0]*1e-3;    % Beam thickness        [m]
xcFront = [0.05     0.25];          % Front beam location   [-]
xcAft   = [0.60     0.80];          % Aft beam location     [-]
TcRatio = [0.09     0.30];          % Airfoil thickness     [-]

% Hard coded values
MaterialID      = 'ti4';

% Optimization Parameters
x0  = [mean(tskin)  mean(tbeam) mean(xcFront)   mean(xcAft)     mean(TcRatio)];   % Initial design vector
UB  = [max(tskin)   max(tbeam)  max(xcFront)    max(xcAft)      max(TcRatio)];    % Upper bounds
LB  = [min(tskin)   min(tbeam)  min(xcFront)    min(xcAft)      min(TcRatio)];    % Lower bounds  
x0n = x0./x0;                       % Normalized design vector
UBn = UB./x0;                       % Normalized upper bounds
LBn = LB./x0;                       % Normalized lower bounds

%% Pylon Constant Parameters

% Factors
MaxLoadFactor       = obj.Controller.getSetting('MaxLoadFactor');   % [-]
UltimateLoadFactor  = 1.5*MaxLoadFactor;                            % [-]
WeightFactor        = 1.3;                                          % [-]

% Systems
EngineParts     = obj.Aircraft.findPart('Engine');
engine          = EngineParts{1};

propeller       = engine.Fan;
centerbody      = engine.Centerbody;
duct            = engine.Nacelle;
pylon           = engine.Pylon;

% Pylon
PylonAngle      = pylon.Dihedral;
PylonChord      = pylon.RootChord;
PylonLength     = pylon.Span; % NOTE that the pylon span is NOT the projected length, but ABSOLUTE length
   
% Table with forces [F(N) angle(deg) xc yc]
Forces = [MaxThrust                                                 180 0.5 0;...
          PylonTipMass*Atmosphere(0).Gravity*cosd(PylonAngle)       -90 0.4 0];

% Material
TensileUltimateStrength     = Material(MaterialID).TensileUltimateStrength;   % [Pa]
ShearModulus                = Material(MaterialID).ShearModulus;              % [Pa]
Density                     = Material(MaterialID).Density;                   % [kg/m^3]

Fx = sum(Forces(:,1).*cosd(Forces(:,2)))*UltimateLoadFactor;
Fy = sum(Forces(:,1).*sind(Forces(:,2)))*UltimateLoadFactor;

%% Pylon Cross-Sectional Shape Definition

% Wingbox Geometry Definitions
% The wingbox will be made accoarding to the idealized boom method, where
% it will be assumed that the cross section is symmetrical. Therefore
% Boom1=Boom3 and Boom2=Boom4, and Length12=Length34
%
% L13 = front spar length
% L24 = aft spar length
% L12 = top panel length
% L34 = bottom panel length

%   B1-----L12------B2
%   |               |
%   L13             L24
%   |               |
%   B3-----L34------B4

% -- Matrix definitions --
% Boom areas, X-coordinates, Y-coordinates, stresses are given in [2x2]
% matrices, where each matrix element corresponds to the B-points in the
% figure shown above. E.g. B(1,2) corresponds with the boom area B2, which
% has X(1,2), Y(1,2), StressNormal(1,2) as coordinates and stresses

% -- Vector definitions -- 
% Panel lengths, ..., are given in vectores accoarding to 
% [top panel; aft spar; bottom panel; front spar]' 
             
%% Optimisation for Minimum Pylon Mass
options = optimset('Display','iter-detailed','Algorithm','sqp', 'diffmaxchange', 0.5,'diffminchange', 0.1, 'MaxIter', 10, 'TolCon', 1e-3, 'TolFun', 1e-3, 'TolX', 1e-2);
% options = optimset('Display','iter-detailed','Algorithm','interior-point', 'diffmaxchange', 0.5,'diffminchange', 0.1, 'MaxIter', 30, 'TolCon', 1e-3, 'TolX', 1e-4);
[XdesN fVal] = fmincon(@Objective, x0n, [], [], [], [], LBn, UBn, @Nonlcon, options);

%% Objective function
function [f] = Objective(XdesN)
    % Get PylonResults
    [PylonResults] = updatePylon(XdesN); 
    % Function to be minimized
    f = PylonResults.Mass;
end

%% Constraints function
function [c, ceq] = Nonlcon(XdesN)
    % Get PylonResults
    [PylonResults] = updatePylon(XdesN); 
    % Constraints
    c1  = PylonResults.MaxStressDirect - TensileUltimateStrength; 
    c2  = PylonResults.MaxStressShear - ShearModulus;
    c   = [c1 c2];
    ceq = [];
end

%% Geometry Update Function
function [PylonResults] = updatePylon(XdesN)
    
% By increasing the beam thickness, the entire structure becomes less
% prone to bending failure. Increasing tbeam has a more significant 
% effect than tskin. 

% x is normalized value
% Get actual values by myltiplying x with x0
Xdes    = XdesN.*x0;
tskin   = Xdes(1);
tbeam   = Xdes(2);
xcFront = Xdes(3);
xcAft   = Xdes(4);
TcRatio = round(Xdes(5),2);

        %% Geometry
        % To start the calculations, an intial wingbox needs to be defined. The
        % stresses in the wingbox are then computed based on the forces acting on
        % the pylon. The wingbox is then optimized for minimum weight
        
        % Update Pylon Section Thickness
        for j = 1:length(pylon.Sections)
            pylon.Sections(j).TcRatio = TcRatio;
        end
        
        % Final airfoil coordinates
        Xshape = pylon.Sections(1).Data(:,1);
        Yshape = pylon.Sections(1).Data(:,2);

        % Initial skin thicknesses [m]
        t12 = tskin; % Plate between B1 and B2
        t34 = tskin; % Plate between B3 and B4
        t13 = tbeam; % Plate between B1 and B3
        t24 = tbeam; % Plate between B2 and B4
        t = [t13 t34 t24 t12]';

        % X-coordinates locations of the booms [m]
        X1 = xcFront*PylonChord; 
        X2 = xcAft*PylonChord; 
        X3 = xcFront*PylonChord; 
        X4 = xcAft*PylonChord; 
        X = [X1 X2; X3 X4];

        % Y-coordinates locations of the booms [m]
        n = length(Xshape);
        [Y1] = interp1(Xshape(1:round(n/2),:), Yshape(1:round(n/2),:), xcFront*PylonChord);
        [Y2] = interp1(Xshape(1:round(n/2),:), Yshape(1:round(n/2),:), xcAft*PylonChord);
        [Y3] = interp1(Xshape(round(n/2)+1:end,:), Yshape(round(n/2)+1:end,:), xcFront*PylonChord);
        [Y4] = interp1(Xshape(round(n/2)+1:end,:), Yshape(round(n/2)+1:end,:), xcAft*PylonChord);
        Y = [Y1 Y2; Y3 Y4];

        % Enclosed area [m^2]
        dxs = 1e-3;                                         % Delta x-distance              [m]
        xs = [];
        ys = [];
        xs = min(min(X)):dxs:max(max(X));                   % New array of x coordinates    [m]
        Spline = fit(max(X)', max(Y)','splineinterp');      % Make spline through upper wingbox coordinates
        for i = 1:length(xs)
            ys(i) = feval(Spline, xs(i));                   % New array of y-coordinates    [m]
        end
        A = 2*trapz(xs, ys);                                % Use trapezoidal rule to compute the enclosed wingbox area

        % Beam/Plate lengths [m]
        L12 = sqrt((X(1,2)-X(1,1))^2+(Y(1,2)-Y(1,1))^2); % Top plate length       [m]
        L34 = sqrt((X(2,2)-X(2,1))^2+(Y(2,2)-Y(2,1))^2); % Bottom plate length    [m]
        L13 = sqrt((X(1,1)-X(2,1))^2+(Y(1,1)-Y(2,1))^2); % Front spar height      [m]
        L24 = sqrt((X(1,2)-X(2,2))^2+(Y(1,2)-Y(2,2))^2); % Aft spar height        [m]
        L = [L13 L34 L24 L12]';

        % Boom areas [m^2]
        B1 = 0.5*(L12*t12 + L13*t13);
        B2 = 0.5*(L12*t12 + L24*t24);
        B3 = 0.5*(L13*t13 + L34*t34);
        B4 = 0.5*(L24*t24 + L34*t34);
        B = [B1 B2; B3 B4];

        % Neutral axis [m]
        Xn = sum(B.*Y)/sum(B); % Vertical offset of the neutral horizontal axis wrt the airfoil horizontal center line
        Yn = sum(B.*X)/sum(B); % Horizontal offset of the neutral vertical axis wrt the airfoil LE

        % Area moment of interitas of the booms 
        dx = X-Yn;                  % Horizontal distance between booms and vertical neutral axis               [m]
        dy = Y-Xn;                  % Vertical distance between booms and horizontal neutral axis               [m]
        Ixx = sum(sum(B.*dy.^2));   % MOI around the horizontal neutral axis                                    [m^4]
        Iyy = sum(sum(B.*dx.^2));   % MOI around the vertical neutral axis                                      [m^4]
        Ixy = 0;                    % MOI around the z-axis, which is 0 in case of a symmetrical cross section  [m^4]

        %% Bending 
        % The bending forces are acting at the root section of the pylon, which is
        % directly connected to the fuselage

        Mx = -Fy*PylonLength;                           % Weight induced bending moment around the horizontal neutral axis  [Nm]     
        My = -Fx*PylonLength;                           % Thrust induced bending moment around the vertical neutral axis    [Nm]   
        StressDirect = Mx./(Ixx*dy) + My./(Iyy*dx);     % Bending moment induced direct stresses in the booms               [Pa]
        MaxStressDirect = abs(max(max(StressDirect)));  % Maximum direct stress in the winb box                             [Pa]
        % NOTE that if the values for StressNormal are:
        % 01. Negative --> the boom is under compression
        % 02. Positive --> the boom is under tension

        % Check for material compliance
        if  MaxStressDirect > TensileUltimateStrength
            ComplianceBending = 'n';
        else
            ComplianceBending = 'y';
        end

        %% Shear
        % The bending forces are acting at the tip section of the pylon, which is
        % directly connected to the propulsion system
        % NOTE that a negative Sx acts in negative x-direction, and vise versa for
        % negative Sy
        Sx = Fx;    % Shear force due to the thrust through the horizontal neutral axis     [N]   
        Sy = Fy;    % Shear force due to the weight                                         [N]

        % Vertical location of the shear line due to the thrust [m]
        if Fx ~= 0
            Y_Sx = sum(Forces(:,1).*cosd(Forces(:,2)).*Forces(:,4))/sum(Forces(:,1).*cosd(Forces(:,2)))*PylonChord;
        else
            Y_Sx = 0;
        end;

        % Horizontal location of the shear line due to the propulsive weight [m]
        if Fy ~= 0
            X_Sy = sum(Forces(:,1).*sind(Forces(:,2)).*Forces(:,3))/sum(Forces(:,1).*sind(Forces(:,2)))*PylonChord;
        else
            X_Sy = 0;
        end

        dx_Sy = X-X_Sy;     % Horizontal distance between the boom X-coordinates and the vertical shear force   [m]
        dy_Sx = Y-Y_Sx;     % Vertical distance between the boom Y-coordinates and the horizontal shear force   [m]

        % Distances to the shear lines intersection point [m]
        % NOTE that the distance should always have a positive value
        % The sign of the shear flow determines if moment is clockwise or counter
        % clockwise
        [d13] = Geometry.getDistance([X_Sy X1 X3],[Y_Sx Y1 Y3]);       
        [d34] = Geometry.getDistance([X_Sy X3 X4],[Y_Sx Y3 Y4]);       
        [d42] = Geometry.getDistance([X_Sy X4 X2],[Y_Sx Y4 Y2]);       
        [d21] = Geometry.getDistance([X_Sy X2 X1],[Y_Sx Y2 Y1]);  

        % Basic shear flow [N/m]
        % The cut will be made at B1
        qb13 = 0;
        qb34 = qb13 -((Sx*Ixx-Sy*Ixy)/(Ixx*Iyy-Ixy^2)) * B3*(X3-X_Sy) - ((Sy*Iyy-Sx*Ixy)/(Ixx*Iyy-Ixy^2)) * B3*(Y3-Y_Sx);
        qb42 = qb34 -((Sx*Ixx-Sy*Ixy)/(Ixx*Iyy-Ixy^2)) * B4*(X4-X_Sy) - ((Sy*Iyy-Sx*Ixy)/(Ixx*Iyy-Ixy^2)) * B4*(Y4-Y_Sx);
        qb21 = qb42 -((Sx*Ixx-Sy*Ixy)/(Ixx*Iyy-Ixy^2)) * B2*(X2-X_Sy) - ((Sy*Iyy-Sx*Ixy)/(Ixx*Iyy-Ixy^2)) * B2*(Y2-Y_Sx);
        qb = [qb13; qb34; qb42; qb21];

        % The unkown open section shear flow qs0 will be computed by taking the moments around 
        % the intersection point of the the shear lines
        % NOTE that positive values act in a counterclockwise direction
        qs0 = ( qb13*L13*d13 + qb34*L34*d34 + qb42*L24*d42 + qb21*L12*d21 ) / (-2*A);

        % Final closed section shear flow values [N/m]
        % qs = qb + qs0
        qs = qb+qs0; 
        qs13 = qs(1);
        qs34 = qs(2);
        qs42 = qs(3);
        qs21 = qs(4);

        % Shear stresses [Pa]
        StressShear = qs./t;
        MaxStressShear = abs(max(max(StressShear)));

        % Check for material compliance
        if  MaxStressShear > ShearModulus
            ComplianceShear = 'n';
        else
            ComplianceShear = 'y';
        end 
        
        %% Buckling
        % Megson - Aircraft Structures, Chapter 9
        % NOTE that this is valid for bending of thin plates
        
        
        
        %% Pylon Results
        
        Volume      = sum(L.*t)*PylonLength;            % Wing box volume   [m^3]
        Mass        = Volume * Density * WeightFactor;  % Wing box mass     [kg]      

        % Results struct
        PylonResults.Material           = MaterialID;
        PylonResults.Mass               = Mass;
        PylonResults.Volume             = Volume;
        PylonResults.Thickness          = t;
        PylonResults.MaxStressDirect    = MaxStressDirect;
        PylonResults.MaxStressShear     = MaxStressShear;
        PylonResults.TensileStrength    = TensileUltimateStrength;
        PylonResults.ShearModulus       = ShearModulus;
        PylonResults.StressDirect       = StressDirect;
        PylonResults.StressShear        = StressShear;
        PylonResults.ComplianceBending  = ComplianceBending;
        PylonResults.ComplianceShear    = ComplianceShear;
        PylonResults.OptimumResults     = XdesN.*x0;
               
end % End of updatePylon function

%% Final Values
% Get optimal values
XdesFin = XdesN.*x0;
tskin   = XdesFin(1);
tbeam   = XdesFin(2);
xcFront = XdesFin(3);
xcAft   = XdesFin(4);
TcRatio = round(XdesFin(5),2);
% Get PylonResults
[PylonResults] = updatePylon(XdesN); 
        
%% Plot Results
Display = 'n';
    
if Display == 'y'

ForcesOn = 'y';

fig_Pylon = obj.Controller.getFigure(301);
clf(fig_Pylon);
set(fig_Pylon,'name','Pylon Cross Section','numbertitle','off')
hold on
    if ForcesOn == 'y'
        for i = 1:size(Forces,1)
            quiver(X_Sy, Y_Sx, Forces(i,1)*cosd(Forces(i,2))/5e3, Forces(i,1)*sind(Forces(i,2))/5e3, 'AutoScale','off', 'Linewidth', 2);         % Thrust force
        end
    end
    plot([0 PylonChord], [Xn Xn], '-.r');                    % Neutral X-axis
    plot([Yn Yn], [max(Yshape) min(Yshape)], '-.r');    % Neutral Y-axis
    plot(Xshape, Yshape, '--b', 'LineWidth', 0.5)
    plot(X(:,1), Y(:,1), '.-k', 'MarkerSize', B1*5e3, 'LineWidth', t13*1e2); % Front spar 
    plot(X(:,2), Y(:,2), '.-k', 'MarkerSize', B2*5e3, 'LineWidth', t24*1e2); % Aft spar 
    plot(X(1,:), Y(1,:), '-k', 'LineWidth', t12*1e3); % Upper panel
    plot(X(2,:), Y(2,:), '-k', 'LineWidth', t34*1e3); % Lower panel
    % use quiver(XSTART, YSTART, Xdir, Ydir, 'AutoScale','off') to plot
    % vector arrows
    axis equal
    grid on
    xlabel('X [m]')
    ylabel('Z [m]')
    % Boom numbers
    text(X1,Y1+0.01*PylonChord,'B1', 'Color', 'r');
    text(X2,Y2+0.01*PylonChord,'B2', 'Color', 'r');
    text(X3,Y3-0.01*PylonChord,'B3', 'Color', 'r');
    text(X4,Y4-0.01*PylonChord,'B4', 'Color', 'r');
    if ForcesOn == 'y'
        legend('Thrust_{DFS}', 'Weight_{DFS}')
    end
         
hold off
 
%% Check for compliance

disp(['ComplianceBending = ', num2str(ComplianceBending)])
disp(['ComplianceShear = ', num2str(ComplianceShear)])
        
% Display results
disp(['-------------------------------------']);
disp(['qs13 = ', num2str(qs13/1e3), ' [N/mm]']);
disp(['qs34 = ', num2str(qs34/1e3), ' [N/mm]']);
disp(['qs42 = ', num2str(qs42/1e3), ' [N/mm]']);
disp(['qs21 = ', num2str(qs21/1e3), ' [N/mm]']);        
    
end
    
toc

end % end of GetPylonMass.m


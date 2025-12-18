function [obj,AreaRatio,Control,OptimumWingPosition,Stability] = xPlotPower(obj,DECDA,DEHDA,Dynamic,LEMACLF,CGMin,CGMax)
%--------------------------------------------------------------------------
% This MATLAB scripts determines the minimum required stabilizing surface
% area and optimum wing position for conventional and canard aircraft 
% configurations. For a three-surface aircraft configuration, the minimum
% required tail areas are calculated corresponding to the assumed canard
% area ratios in the DependentVariables.m file. The optimum stabilizing
% surface areas for a three-surface aircraft are determined in the
% TSAOptimziation.m file. A center of gravity ranges diagram, based on the
% loading diagrams is set up. Together with the x-plot the optimum wing
% position and the minimum required stabilizing surface area is determined.
%
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Obtain the required parts, define structures and obtain the 
% Class2WeightEstimation results

% Obtain the wing and fuselage
Wing = obj.Aircraft.findPart('MainWing');
Fuselage = obj.Aircraft.findPart('Fuselage');

% Obtain the main gear
MainGear = obj.Aircraft.Parts.MainGear1;

% Define structures
Stability = struct;
Control = struct;
AreaRatio = struct;

% Obtain the Class2WeightEstimation results
Class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');

%% Determine input dependent parameters

% Obtain the wing area
WingArea = Wing.surfaceArea/2;

% Obtain the wing MAC and LEMAC
[MAC] = Wing.meanAeroChord;

% Obtain the cruise mass
CruiseMass = Class2Results.MTOMMission.InitialCruiseMass;

% Determine the tail moment arm
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1

    % Obtain the required parts
    Tail = obj.Aircraft.findPart('HorizontalTail');
    Fuselage = obj.Aircraft.findPart('Fuselage');

    % Obtain the MAC and LEMAC of the tail
    [tMAC,tLEMAC] = Tail.meanAeroChord;
    tLEMAC = tLEMAC(1);
    
    % Determine the locations of the LEMAC 
    LEMAC = LEMACLF*Fuselage.Length;

    % Determine the moment arm of the tail
    Lh = ((tLEMAC + 0.25*tMAC) - (LEMAC + 0.25*MAC))';
      
end
    
% Determine the canard moment arm    
if strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    % Obtain the required parts
    Canard = obj.Aircraft.findPart('Canard');
    Fuselage = obj.Aircraft.findPart('Fuselage');    

    % Obtain the MAC and LEMAC of the tail
    [cMAC,cLEMAC] = Canard.meanAeroChord;
    cLEMAC = cLEMAC(1);
    
    % Determine the locations of the LEMAC 
    LEMAC = LEMACLF*Fuselage.Length;    

    % Determine the moment arm of the tail
    Lc = (cLEMAC + 0.25*cMAC) - (LEMAC + 0.25*MAC);    
    
end

%% Stick-fixed neutral points. Torenbeek Equation 9-6.

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Stability.StickFixedNPPower(:,i) = obj.Aero.XAC.Aircraft.Cruise(i) + (obj.Aero.CLa.Tail.CruisePower / obj.Aero.CLa.WingFuselage.CruisePower)*((1 - DEHDA.Prop.Cruise) * obj.AircraftData.AreaRatio * Lh(i) / MAC * obj.Aero.VhVPower.Cruise(1)^2);
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Stability.StickFixedNP(:,i) = obj.Aero.XAC.Aircraft.Cruise(i) + (obj.Aero.CLa.Canard.Cruise / obj.Aero.CLa.WingFuselage.Cruise)*((1 - DECDA) * obj.AircraftData.AreaRatio * Lc(i) / MAC * obj.Aero.VcV^2);
    end
% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    % Run for the number of ScS area ratios
    for i = 1:length(obj.AircraftData.Canard.AreaRatio)
        Stability.StickFixedNP(:,i) = obj.Aero.XAC.Aircraft.Cruise + (obj.Aero.CLa.Tail.Cruise / obj.Aero.CLa.WingFuselage.Cruise)*((1 - DEHDA) * obj.AircraftData.AreaRatio * Lh / MAC * obj.Aero.VhV^2) + ...
                                                                 (obj.Aero.CLa.Canard.Cruise / obj.Aero.CLa.WingFuselage.Cruise)*((1 - DECDA) * obj.AircraftData.Canard.AreaRatio(i) * Lc / MAC * obj.Aero.VcV^2);                                                                                              
    end
end

%% Subtract the static margin from the stick-fixed neutral points

% Subtract the static margin from the stick-fixed neutral points
Stability.StickFixedNPSMPower = Stability.StickFixedNPPower - obj.Aero.SM;

%% Stick-fixed maneuver points. Torenbeek Equation 9-20.

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Stability.StickFixedMPPower(:,i) = Stability.StickFixedNPSMPower(:,i) + 0.55*obj.Aero.Density.Cruise*obj.Aero.Gravity*((Lh(i).^2*obj.Aero.CLa.Tail.CruisePower)/(CruiseMass*MAC));    
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Stability.StickFixedMP(:,i) = Stability.StickFixedNPSM(:,i) + 0.55*obj.Aero.Density.Cruise*obj.Aero.Gravity*((Lc(i).^2*obj.Aero.CLa.Canard.Cruise)/(CruiseMass*MAC));    
    end
end

%% Contral capacity required to stall. Torenbeek Equation 9-40.

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.Stall(:,i) = obj.Aero.XAC.Aircraft.Landing(i) - obj.Aero.CMac.Landing / obj.Aero.CL.Landing + (obj.Aero.CLh / obj.Aero.CL.Landing) * obj.AircraftData.AreaRatio * Lh(i) / MAC * obj.Aero.VhV^2;
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.Stall(:,i) = obj.Aero.XAC.Aircraft.Landing(i) - obj.Aero.CMac.Landing / obj.Aero.CL.Landing + (obj.Aero.CLc / obj.Aero.CL.Landing) * obj.AircraftData.AreaRatio * Lc(i) / MAC * obj.Aero.VcV^2;
    end
% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    % Run for the number of ScS area ratios
    for i = 1:length(obj.AircraftData.Canard.AreaRatio)
            Control.Stall(:,i) = obj.Aero.XAC.Aircraft.Landing - obj.Aero.CMac.Landing / obj.Aero.CL.Landing + (obj.Aero.CLh / obj.Aero.CL.Landing) * obj.AircraftData.AreaRatio * Lh / MAC * obj.Aero.VhV^2 ...
                                                           - obj.Aero.CMac.Landing / obj.Aero.CL.Landing + (obj.Aero.CLc / obj.Aero.CL.Landing) * obj.AircraftData.Canard.AreaRatio(i) * Lc / MAC * obj.Aero.VcV^2;
    end    
end

%% Rotation capacity required during take-off

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.TakeoffRotationPower(:,i) = (((((Lh(i)/MAC)*obj.AircraftData.AreaRatio)-(obj.Aero.CL.Rotation.TakeoffPower/obj.Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((obj.Aero.Etah.TakeoffPower(i)*obj.Aero.Etaqh.TakeoffPower*obj.Aero.CLh)/obj.Aero.CL.Takeoff)-(obj.Aero.CMC4.TakeoffPower/obj.Aero.CL.Takeoff))*((-MAC*obj.Aero.Velocity.VR.Takeoff^2)/(obj.Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-obj.AircraftData.ZT(1)*obj.Aero.PropThrustWeight.Takeoff))))*(obj.Aero.Velocity.VR.Takeoff^2/obj.Aero.Velocity.VS.Takeoff^2);
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.TakeoffRotation(:,i) = (((((Lc(i)/MAC)*obj.AircraftData.AreaRatio)-(obj.Aero.CL.Rotation.Takeoff/obj.Aero.CLc)*(MainGear.Position(1)/MAC-0.25*MAC))*((obj.Aero.Etac.Takeoff(i)*obj.Aero.Etaqc.Takeoff*obj.Aero.CLc)/obj.Aero.CL.Takeoff)-(obj.Aero.CMC4.Takeoff/obj.Aero.CL.Takeoff))*((-MAC*obj.Aero.Velocity.VR.Takeoff^2)/(obj.Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-obj.AircraftData.ZT(1)*obj.Aero.PropThrustWeight.Takeoff))))*(obj.Aero.Velocity.VR.Takeoff^2/obj.Aero.Velocity.VS.Takeoff^2);
    end
end

%% Rotation capacity required during landing flare-out

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.LandingFlare(:,i) = (((((Lh(i)/MAC)*obj.AircraftData.AreaRatio)-(obj.Aero.CL.Rotation.Landing/obj.Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((obj.Aero.Etah.Landing(i)*obj.Aero.Etaqh.Landing*obj.Aero.CLh)/obj.Aero.CL.Landing)-(obj.Aero.CMC4.Landing/obj.Aero.CL.Landing))*((-MAC*obj.Aero.Velocity.VR.Landing^2)/(obj.Aero.Velocity.VS.Landing^2*(MainGear.Position(1)-obj.AircraftData.ZT(1)*obj.Aero.PropThrustWeight.Landing))))*(obj.Aero.Velocity.VR.Landing^2/obj.Aero.Velocity.VS.Landing^2);
    end
% Canard aircraft
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:length(obj.AircraftData.AreaRatio)
        Control.LandingFlare(:,i) = (((((Lc(i)/MAC)*obj.AircraftData.AreaRatio)-(obj.Aero.CL.Rotation.Landing/obj.Aero.CLc)*(MainGear.Position(1)/MAC-0.25*MAC))*((obj.Aero.Etac.Landing(i)*obj.Aero.Etaqc.Landing*obj.Aero.CLc)/obj.Aero.CL.Landing)-(obj.Aero.CMC4.Landing/obj.Aero.CL.Landing))*((-MAC*obj.Aero.Velocity.VR.Landing^2)/(obj.Aero.Velocity.VS.Landing^2*(MainGear.Position(1)-obj.AircraftData.ZT(1)*obj.Aero.PropThrustWeight.Landing))))*(obj.Aero.Velocity.VR.Landing^2/obj.Aero.Velocity.VS.Landing^2);
    end
end

%% Rotation capacity required during GoAround in case of TurboProp

if strcmp(obj.AircraftData.EngineType,'TurboProp')

    % Conventional aircraft
    if strcmp(obj.Aircraft.Type,'Conventional') == 1
        % Run for the number of data points
        for i = 1:length(obj.AircraftData.AreaRatio)
            Control.GoAround(:,i) = (((((Lh(i)/MAC)*obj.AircraftData.AreaRatio)-(obj.Aero.CL.Rotation.GoAround/obj.Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((obj.Aero.Etah.GoAround(i)*obj.Aero.Etaqh.GoAround*obj.Aero.CLh)/obj.Aero.CL.Landing)-(obj.Aero.CMC4.GoAround/obj.Aero.CL.Takeoff))*((-MAC*obj.Aero.Velocity.VR.Takeoff^2)/(obj.Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-obj.AircraftData.ZT(1)*obj.Aero.PropThrustWeight.Takeoff))))*(obj.Aero.Velocity.VR.Takeoff^2/obj.Aero.Velocity.VS.Takeoff^2);
        end
    end
%% Determine the center of gravity ranges in the xplots for all the 
% wing positions or canard to wing area ratios.

% First determine the center of gravity ranges present the xplots for all
% the different wing positions and area ratios

% Define empty matrix
XPLOTCGRANGES = zeros(length(obj.AircraftData.AreaRatio),length(obj.AircraftData.AreaRatio));

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    
    % Run for the number of wing positions
    for j = 1:length(obj.AircraftData.AreaRatio)

        % Run for the number of area ratios
        for i = 1:length(obj.AircraftData.AreaRatio)

            % Determine the CG ranges
            XPLOTCGRANGES(i,j) = (min([Stability.StickFixedNPSMPower(i,j) Stability.StickFixedMPPower(i,j)])) - (max([Control.Stall(i,j) Control.TakeoffRotationPower(i,j) Control.LandingFlare(i,j) Control.GoAround(i,j)]));
            
            
        end

    end   
    
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    
    % Run for the number of wing positions
    for j = 1:length(obj.AircraftData.AreaRatio)

        % Run for the number of area ratios
        for i = 1:length(obj.AircraftData.AreaRatio)

            % Determine the CG ranges
            XPLOTCGRANGES(i,j) = (max(Control.Stall(i,j))) - (min(Stability.StickFixedNPSM(i,j)));
            
        end

    end       
    
% Three surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    % Run for the number of wing positions
    for j = 1:length(obj.AircraftData.AreaRatio)

        % Run for the number of fixed canard-to-wing area ratios
        for i = 1:length(obj.AircraftData.Canard.AreaRatio)

            % Determine the CG ranges
            XPLOTCGRANGES(j,i) = (min(Stability.StickFixedNPSM(j,i))) - (max(Control.Stall(j,i)));

        end

    end
    
end

%% Determine the optimum wing position for the conventional and canard 
% aircraft configurations

% Conventional and canard configuration
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Canard') == 1      

    % Determine the center of gravity ranges for the different wing positions
    % from the loading diagram
    LOADINGCGRANGES = CGMax - CGMin;

    % Determine the optimum wing position and the minimum required area
    % Define the iteration difference
    if strcmp(obj.Aircraft.Type,'Conventional') == 1
        IterDiv = 0.01;
    elseif strcmp(obj.Aircraft.Type,'Canard') == 1
        IterDiv = 0.50;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
        IterDiv = 0.01;        
    end

    % Set both initial iteration steps to 1
    i = 1;
    j = 1;

    % Assign initial dummy values in order to start the while loop
    xCONTROL = 1;
    xCGMIN = 0;

    % Run the global while loop. Each iteration represents a new position on
    % the loading diagram
    while abs(xCONTROL - xCGMIN) > IterDiv

        % Run the sub while loop (each iteration represents a new position on 
        % the scissor plot)
        while LOADINGCGRANGES(j) < XPLOTCGRANGES(i,j)

            % Add one step to the sub loop
            i = i + 1;

        end

        % Obtain the x-location of the dominant forward center of gravity
        % limit. 
        % Conventional aircraft
        if strcmp(obj.Aircraft.Type,'Conventional') == 1
            xCONTROL = (max([Control.Stall(i,j) Control.TakeoffRotationPower(i,j) Control.LandingFlare(i,j) Control.GoAround(i,j)]));
            xSTABILITY = min(Stability.StickFixedNPPower(i,j));
        % Canard aircraft
        elseif strcmp(obj.Aircraft.Type,'Canard') == 1
            xCONTROL = (max(Control.Stall(i,j)));    
            xSTABILITY = min(Stability.StickFixedNP(i,j));            
        end

        % Obtain the x-location of the CGmin value, this has to match with the
        % dominant forward cg location
        xCGMIN = CGMin(j);

        % Add one step to the global loop
        j = j + 1;

    end
    
% Three-Surface configuration    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    % Obtain the LEMAC and the MAC
    [MAC,LEMAC] = Wing.meanAeroChord;
    LEMAC = LEMAC(1);
    
    % Calculate CGMin and CGMax w.r.t. LEMAC and MAC
    CGMin = (CGMin-LEMAC)/MAC;
    CGMax = (CGMax-LEMAC)/MAC;
    
    % Determine the center of gravity ranges for the different wing positions
    % from the loading diagram
    LOADINGCGRANGES = CGMax - CGMin;    
   
    % Define empty vector
    MinimumAreaRatio = zeros(length(obj.AircraftData.Canard.AreaRatio),1);
    
    % Run for the number of ScS area ratios
    for i = 1:length(obj.AircraftData.Canard.AreaRatio)
        
        j = 1;
        while LOADINGCGRANGES < XPLOTCGRANGES(j,i)
            j = j + 1;
        end
        
    % Determine the area ratio
    MinimumAreaRatio(i) = obj.AircraftData.AreaRatio(j);
        
    end
    
end    

% Optimum i Location
OptimumI = j;

%% Define the optimum wing position and the minimum required area

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1
    
    % Minimum required tail to wing area ratio
    AreaRatio.Tail = obj.AircraftData.AreaRatio(i);
    
    % Minimum required tail area
    MinimumArea = AreaRatio.Tail*WingArea;
    
    % Define the optimum LEMAC / Lf position
    OptimumLEMACLF = LEMACLF(j);   
     
    % Calculate the final CG range
    FinalCGRange = XPLOTCGRANGES(i,j);

    % Calculte the final x-location of the dominant control limit
    xSTABILITY = xCONTROL + FinalCGRange;
    
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1     

    % Minimum required canard to wing area ratio
    AreaRatio.Canard = obj.AircraftData.AreaRatio(i);
    
    % Minimum required tail area
    MinimumArea = AreaRatio.Canard*WingArea;
    
    % Define the optimum LEMAC / Lf position
    OptimumLEMACLF = LEMACLF(j);   
    
    % Calculate the final CG range
    FinalCGRange = XPLOTCGRANGES(i,j);

    % Calculte the final x-location of the dominant stability limit
    xSTABILITY = xCONTROL - FinalCGRange;

% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    % Define the minimum tail to wing area ratios for all the canard to
    % wing area ratios
    AreaRatio.Tail = MinimumAreaRatio;
    
    % Maintain all the initial canard area ratios
    AreaRatio.Canard = obj.AircraftData.Canard.AreaRatio;
            
end

% Obtain the default wing  LEMAC / Lf locataion
Wing = obj.Aircraft.findPart('MainWing');

% Obtain the wing MAC and LEMAC
[~,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

% Define the default wing position
DefaultWing = LEMAC / Fuselage.Length;

%% Define parameters which applies to all plots

LabelFontSize = 16;
LabelFontWeight = 'bold'; % normal or bold
TextFontSize = 16;
LineWidth = 1.5;
LineColor = 'k';
PointColor = 'kx';
LineStyle = 'k-.';
PointSize = 5;
NumberPosition = 60;

%% Plot the optimum wing position plot

if obj.AircraftData.ShowFigures == 1

    % Conventional and canard aircraft
    if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
       strcmp(obj.Aircraft.Type,'Canard') == 1  
   
        fileName = 'Optimum Wing Position.jpg';

        % Define the plot window size
        ScreenSize = get(0,'ScreenSize');
        ScreenWidth = ScreenSize(3);
        WindowWidth = ScreenSize(3)/2;
        Position = [ScreenWidth/4 ((ScreenSize(4)-WindowWidth))/2 WindowWidth WindowWidth];

        % Define the optimum wing location text string
        OptimumWingText = sprintf('LEMAC / L_f = %1.3f',OptimumLEMACLF);
        DefaultWingText = sprintf('LEMAC / L_f = %1.3f',DefaultWing);
        OptimumText = 'OPTIMUM';
        DefaultText = 'DEFAULT';

        fig1 = obj.Controller.getFigure();
        plot(CGMin,LEMACLF,LineColor,'LineWidth',LineWidth)
        hold on
        plot(CGMax,LEMACLF,LineColor,'LineWidth',LineWidth)
        plot([CGMin(floor(length(CGMin)/2)) CGMax(floor(length(CGMax)/2))],[DefaultWing DefaultWing],LineColor,'LineWidth',LineWidth)
        plot([min(CGMin) CGMax(floor(length(CGMax)/2))],[DefaultWing DefaultWing],LineColor,'LineWidth',LineWidth)
        plot([CGMin(j) CGMax(j)],[OptimumLEMACLF OptimumLEMACLF],LineColor,'LineWidth',LineWidth)
        plot([min(CGMin) CGMin(j)],[OptimumLEMACLF OptimumLEMACLF],LineColor,'LineWidth',LineWidth)
        plot(CGMax(j),OptimumLEMACLF,PointColor,'LineWidth',PointSize)
        plot(CGMin(j),OptimumLEMACLF,PointColor,'LineWidth',PointSize)
        plot(CGMax(floor(length(CGMax)/2)),DefaultWing,PointColor,'LineWidth',PointSize)
        plot(CGMin(floor(length(CGMin)/2)),DefaultWing,PointColor,'LineWidth',PointSize)
        plot([CGMax(j) CGMax(j)],[min(LEMACLF) OptimumLEMACLF],LineStyle,'LineWidth',LineWidth)
        plot([CGMin(j) CGMin(j)],[min(LEMACLF) OptimumLEMACLF],LineStyle,'LineWidth',LineWidth)
        plot(CGMax(j),min(LEMACLF),PointColor,'LineWidth',PointSize)
        plot(CGMin(j),min(LEMACLF),PointColor,'LineWidth',PointSize)
        hold off
                
        % Add text to the plot
        PositionDefaultText = [(CGMin(floor(length(CGMin)/2))+CGMax(floor(length(CGMax)/2)))/2-0.1 (DefaultWing + (LEMACLF(1) - LEMACLF(end))*2.5/100)];
        PositionOptimumText = [(xCONTROL + xSTABILITY)/2-0.1 (OptimumLEMACLF + (LEMACLF(1) - LEMACLF(end))*2.5/100)];
        PositionDefaultWingText = [min(CGMin) + 0.1*(max(CGMax) - min(CGMin)) (DefaultWing - (LEMACLF(1) - LEMACLF(end))*2.5/100)];
        PositionOptimumWingText = [min(CGMin) + 0.1*(max(CGMax) - min(CGMin)) (OptimumLEMACLF - (LEMACLF(1) - LEMACLF(end))*2.5/100)];
        text(PositionDefaultText(1),PositionDefaultText(2),DefaultText,'FontSize',TextFontSize)
        text(PositionOptimumText(1),PositionOptimumText(2),OptimumText,'FontSize',TextFontSize)
        text(PositionDefaultWingText(1),PositionDefaultWingText(2),DefaultWingText,'FontSize',TextFontSize)
        text(PositionOptimumWingText(1),PositionOptimumWingText(2),OptimumWingText,'FontSize',TextFontSize)

        % Define the plot parameters
        grid on
        axis([min(CGMin) max(CGMax) min(LEMACLF) max(LEMACLF)])
        xlabel('x_{cg} w.r.t. LEMAC / MAC[-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
        ylabel('LEMAC / L_f [-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
        set(fig1,'OuterPosition',Position,'visible','on');
        
        % Save the loading diagram plots
        saveas(fig1,fullfile(obj.AircraftData.dirName, fileName))      

    end
    
end

%% Plot the xPlot

if obj.AircraftData.ShowFigures == 1   

    % Conventional and canard aircraft
    if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
       strcmp(obj.Aircraft.Type,'Canard') == 1 

        % Start new window
        fig2 = obj.Controller.getFigure();
        
        fileName = 'XPLOT.jpg';

        % Define the y-axis values for the x-plot
        Yvalues = obj.AircraftData.AreaRatio*WingArea;

        % Plot the cg limitations which apply to all configurations
        if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
           strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
           strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 

            % Plot the cg limitations for the corresponding optimum wing location
            hold on            
            plot(Stability.StickFixedNPPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
            plot(Stability.StickFixedNPSMPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
            plot(Control.Stall(:,j),Yvalues,LineColor,'LineWidth',LineWidth)

        end

        % Plot the cg limitations which apply to the conventional aircraft and
        % canard aircraft
        if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
           strcmp(obj.Aircraft.Type,'Canard') == 1

            % Plot the cg limitations for the corresponding optimum wing location
            hold on            
            if strcmp(obj.Aircraft.Type,'Conventional') == 1 
                plot(Stability.StickFixedMPPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth)                
                plot(Control.LandingFlare(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
                plot(Control.TakeoffRotationPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth) 
                plot(Control.GoAround(:,j),Yvalues,LineColor,'LineWidth',LineWidth)                
            end

        end

        % Plot the remaining cg limitations which only apply to conventional
        % aircraft
        if strcmp(obj.Aircraft.Type,'Conventional') == 1

            % Plot the cg limitations for the corresponding optimum wing location
            hold on            
            plot(Dynamic.SP.AFTPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
            plot(Dynamic.SP.FWDPower(:,j),Yvalues,LineColor,'LineWidth',LineWidth)

        end

        % Define configuration dependent plot parameters
        % Conventional aircraft
        if strcmp(obj.Aircraft.Type,'Conventional') == 1
            xMin = min(min([Stability.StickFixedNPPower(:,j) Stability.StickFixedNPSMPower(:,j) Control.Stall(:,j) Stability.StickFixedMPPower(:,j) Control.TakeoffRotationPower(:,j) Control.LandingFlare(:,j) Dynamic.SP.AFTPower(:,j) Dynamic.SP.FWDPower(:,j)]));
            xMax = max(max([Stability.StickFixedNPPower(:,j) Stability.StickFixedNPSMPower(:,j) Control.Stall(:,j) Stability.StickFixedMPPower(:,j) Control.TakeoffRotationPower(:,j) Control.LandingFlare(:,j) Dynamic.SP.AFTPower(:,j) Dynamic.SP.FWDPower(:,j)]));
                        
            % Plot text
            text(Stability.StickFixedNPPower(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Stability.StickFixedNPSMPower(NumberPosition,j),Yvalues(NumberPosition),'2,4','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Control.Stall(NumberPosition,j),Yvalues(NumberPosition),'3','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
%             text(0.7,60,'4','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Control.TakeoffRotationPower(NumberPosition,j),Yvalues(NumberPosition),'5','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Dynamic.SP.AFTPower(NumberPosition,j),Yvalues(NumberPosition),'7','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
            text(Dynamic.SP.FWDPower(NumberPosition,j),Yvalues(NumberPosition),'8','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
            text(Control.LandingFlare(NumberPosition,j),Yvalues(NumberPosition),'6','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
            text(Control.GoAround(NumberPosition,j),Yvalues(NumberPosition),'9','FontSize',TextFontSize,'FontWeight',LabelFontWeight)

            YLabelText = 'Horizontal Stabilizer Surface Area [m^2]';
            hleg = legend('1. Stick-Fixed NP','2. Stick-Fixed NP - SM','3. Control Stall','4. Stick-Fixed MP','5. Take-off Rotation','6. Landing Flare','7. SP-AFT','8. SP-FWD','9. Go Around');
            if xMin < -2
                xMin = -2;
            end
            
        % Canard aircraft
        elseif strcmp(obj.Aircraft.Type,'Canard') == 1
            xMin = min(min([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j)]));
            xMax = max(max([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j)]));
            
            % Plot text
%             text(Stability.StickFixedNP(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Stability.StickFixedNPSM(NumberPosition,j),Yvalues(NumberPosition),'2','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            text(Control.Stall(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
            
            YLabelText = 'Canard Surcace Area [m^2]'; 
            hleg = legend('1 Stick-Fixed NP - SM','2 Control Stall');        
            if xMin < -2
                xMin = -2;
            end    
        end

        if strcmp(obj.Aircraft.Type,'Canard') == 1
            plot([-3 xCONTROL],[MinimumArea MinimumArea],LineColor,'LineWidth',LineWidth)
        else
%             plot([xMin xCONTROL],[MinimumArea MinimumArea],'r-','LineWidth',LineWidth)
%             plot([xCONTROL xSTABILITY],[MinimumArea MinimumArea],'r','LineWidth',LineWidth)
        end
            
        plot(xCONTROL,MinimumArea,PointColor,'LineWidth',PointSize)
        plot(xSTABILITY,MinimumArea,PointColor,'LineWidth',PointSize)
        plot(xCONTROL,0,PointColor,'LineWidth',PointSize)
        plot(xSTABILITY,0,PointColor,'LineWidth',PointSize)
        plot([xCONTROL xCONTROL],[0 MinimumArea],LineStyle,'LineWidth',LineWidth)
        plot([xSTABILITY xSTABILITY],[0 MinimumArea],LineStyle,'LineWidth',LineWidth) 
        hold off
        
        % Define the plot parameters
        grid on
        if strcmp(obj.Aircraft.Type,'Canard') == 1
            axis([-3 0.5 0 WingArea])
        else
            axis([xMin xMax 0 WingArea])
        end
        xlabel('x_{cg} w.r.t. LEMAC / MAC[-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
        ylabel(YLabelText,'FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
        set(hleg,'Location','NorthEastOutside','FontSize',LabelFontSize)
        set(fig2,'OuterPosition',Position,'visible','on');
        
        % Save the loading diagram plots
        saveas(fig2,fullfile(obj.AircraftData.dirName,fileName))  
    end
    
end

%% Define the optimum wing position

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1

    % Define the optimum wing position
    OptimumWingPosition = Wing.Position(1) - (DefaultWing - OptimumLEMACLF)*Fuselage.Length;

% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1 

    % Define the optimum wing position
    OptimumWingPosition = Wing.Position(1) - (DefaultWing - OptimumLEMACLF)*Fuselage.Length;

% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1

    % Define the optimum wing position
    OptimumWingPosition = Wing.Position(1);

end

%% Determine the aerodynamic centers of the aircraft corresponding to the 
% optimum wing position

% Define the final aerodynamic center values for the conventional and
% canard aircraft, where the wing position is optimized
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Canard') == 1     

    obj.Aero.XAC.FUSnose.Cruise = obj.Aero.XAC.FUSnose.Cruise(OptimumI);
    obj.Aero.XAC.WingFuselage.Cruise = obj.Aero.XAC.WingFuselage.Cruise(OptimumI);
    obj.Aero.XAC.Aircraft.Cruise = obj.Aero.XAC.Aircraft.Cruise(OptimumI);
    obj.Aero.XAC.FUSnose.Landing = obj.Aero.XAC.FUSnose.Landing(OptimumI);
    obj.Aero.XAC.Aircraft.Landing = obj.Aero.XAC.Aircraft.Landing(OptimumI);

end
    
end
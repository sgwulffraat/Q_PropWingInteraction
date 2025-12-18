function [obj,AreaRatio,Control,OptimumWingPosition,Stability] = xPlot(obj,DECDA,DEHDA,Dynamic,LEMACLF,CGMin,CGMax,Aero,AircraftData)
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
% Modified and corrected by: Malcom Brown (2015)
%--------------------------------------------------------------------------
%% Obtain the required parts, define structures and obtain the 
% Class2WeightEstimation results

% Obtain the wing and fuselage
Wing = obj.Aircraft.findPart('MainWing');

% Obtain the main gear
MainGear = obj.Aircraft.Parts.MainGear1;

% Define structures
Stability = struct;
Control = struct;
AreaRatio = struct;

% Obtain the Class2WeightEstimation results
Class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');

%% Determine input dependent parameters

% Obtain the wing MAC and LEMAC
[MAC,LEMACOrig] = Wing.meanAeroChord;

% Obtain the cruise mass
CruiseMass = Class2Results.HarmonicMission.MTOM;

% Determine the tail moment arm
if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1 || ...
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
if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Stability.StickFixedNP(:,i) = (Aero.XAC.Aircraft.Cruise(i) + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - DEHDA.Jet) * AircraftData.AreaRatio * Lh(i) / MAC * Aero.VhV(1)^2))';
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Stability.StickFixedNP(:,i) = Aero.XAC.Aircraft.Cruise(i) + (Aero.CLa.Canard.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - DECDA) * AircraftData.AreaRatio * Lc(i) / MAC * Aero.VcV^2);
    end
% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    % Run for the number of ScS area ratios
    for i = 1:length(AircraftData.Canard.AreaRatio)
        Stability.StickFixedNP(:,i) = Aero.XAC.Aircraft.Cruise + (Aero.CLa.Tail.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - DEHDA.Jet) * AircraftData.AreaRatio * Lh / MAC * Aero.VhV^2) + ...
                                                                 (Aero.CLa.Canard.Cruise / Aero.CLa.WingFuselage.Cruise)*((1 - DECDA) * AircraftData.Canard.AreaRatio(i) * Lc / MAC * Aero.VcV^2);                                                                                              
    end
end

%% Subtract the static margin from the stick-fixed neutral points

% Subtract the static margin from the stick-fixed neutral points
Stability.StickFixedNPSM = Stability.StickFixedNP - Aero.SM;

%% Stick-fixed maneuver points. Torenbeek Equation 9-20.

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Stability.StickFixedMP(:,i) = Stability.StickFixedNPSM(:,i) + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lh(i).^2*Aero.CLa.Tail.Cruise)/(CruiseMass*MAC));    
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Stability.StickFixedMP(:,i) = Stability.StickFixedNPSM(:,i) + 0.55*Aero.Density.Cruise*Aero.Gravity*((Lc(i).^2*Aero.CLa.Canard.Cruise)/(CruiseMass*MAC));    
    end
end

%% Contral capacity required to stall. Torenbeek Equation 9-40.

% Conventional aircraft
if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Aero.CLah.Landing = Aero.CL.Landing-Aero.CLh.*(Aero.VhV^2*AircraftData.AreaRatio);
        Control.Stall(:,i) = (Aero.XAC.Aircraft.LandingClean(i) - Aero.CMac.Aircraft.Landing ./ Aero.CLah.Landing + (Aero.CLh / Aero.CL.Landing) * AircraftData.AreaRatio * Lh(i) / MAC * Aero.VhV^2)';
    end
% Canard aircraft    
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    % Run for the number of data points
    for i = 1:AircraftData.DataPoints
        Control.Stall(:,i) = Aero.XAC.Aircraft.Landing(i) - Aero.CMac.Aircraft.Landing / Aero.CL.Landing + (Aero.CLc / Aero.CL.Landing) * AircraftData.AreaRatio * Lc(i) / MAC * Aero.VcV^2;
    end
% Three-Surface aircraft    
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    % Run for the number of ScS area ratios
    for i = 1:length(AircraftData.Canard.AreaRatio)
            Control.Stall(:,i) = Aero.XAC.Aircraft.Landing - Aero.CMac.Landing / Aero.CL.Landing + (Aero.CLh / Aero.CL.Landing) * AircraftData.AreaRatio * Lh / MAC * Aero.VhV^2 ...
                                                           - Aero.CMac.Landing / Aero.CL.Landing + (Aero.CLc / Aero.CL.Landing) * AircraftData.Canard.AreaRatio(i) * Lc / MAC * Aero.VcV^2;
    end    
end

%% Rotation capacity required during take-off

% Conventional aircraft
% if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
%    strcmp(obj.Aircraft.Type,'Bizjet') == 1
%     % Run for the number of data points
%     for i = 1:AircraftData.DataPoints
%         switch AircraftData.EngineType
%             case 'TurboFan'
%                 x_cg = linspace(3,7,5);
%                 for t = 1:length(x_cg)
%                 One = Aero.CL.Takeoff/(Aero.Etah.Takeoff(i)*Aero.Etaqh.Takeoff*Aero.CLh);
%                 Two = Aero.CMC4.Takeoff/Aero.CL.Takeoff;
%                 Three = (Aero.Velocity.VS.Takeoff/Aero.Velocity.VR.Takeoff)^2;
%                 Four = ((MainGear.Position(1)-LEMAC(i))-AircraftData.ZT(1)*Aero.ThrustWeight-x_cg(t))/MAC;
%                 Five = (Aero.CL.Rotation.Takeoff/Aero.CLh)*((MainGear.Position(1)-LEMAC(i))/MAC-0.25);
%                 TailVol(t) = One*(Two-Three*Four)+Five;
%                 Sh_s(t) = TailVol(t)*MAC/Lh(i);
%                 end
%                 Vol = Sh_s(4).*(Lh(i)/MAC);
%                 Multi = Aero.Etah.Takeoff(i)*Aero.Etaqh.Takeoff*Aero.CLh/Aero.CL.Takeoff;
%                 Sec = (Aero.CL.Rotation.Takeoff/Aero.CLh)*((MainGear.Position(1)-LEMAC(i))/MAC-0.25);
%                 Third = Aero.CMC4.Takeoff/Aero.CL.Takeoff;
%                 firMulti = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2;
%                 Remain = ((MainGear.Position(1)-LEMAC(i))-AircraftData.ZT(1)*Aero.ThrustWeight)/MAC;
%                 X(i,:) = firMulti*(Multi*(Vol-Sec)-Third)+Remain;
%                 u = firMulti*(Multi*(Vol-Sec)-Third)+Remain;
%                 
%                 Control.TakeoffRotation(:,i) = (Aero.Velocity.VR.Takeoff/Aero.Velocity.VS.Takeoff)^2*((Aero.Etah.Takeoff(i)*Aero.Etaqh.Takeoff*Aero.CLh/Aero.CL.Takeoff)*(AircraftData.AreaRatio.*(Lh(i)/MAC)-(Aero.CL.Rotation.Takeoff/Aero.CLh)*((MainGear.Position(1)-LEMAC(1))/MAC-0.25))-Aero.CMC4.Takeoff/Aero.CL.Takeoff)+((MainGear.Position(1)-LEMAC(1))-AircraftData.ZT(1)*Aero.ThrustWeight)/MAC;
% %                 Control.TakeoffRotation(:,i) = (((((Lh(i)/MAC)*AircraftData.AreaRatio)-(Aero.CL.Rotation.Takeoff/Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((Aero.Etah.Takeoff(i)*Aero.Etaqh.Takeoff*Aero.CLh)/Aero.CL.Takeoff)-(Aero.CMC4.Takeoff/Aero.CL.Takeoff))*((-MAC*Aero.Velocity.VR.Takeoff^2)/(Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-AircraftData.ZT(1)*Aero.ThrustWeight))))*(Aero.Velocity.VR.Takeoff^2/Aero.Velocity.VS.Takeoff^2);
%             case 'TurboProp'
%                 Control.TakeoffRotation(:,i) = (((((Lh(i)/MAC)*AircraftData.AreaRatio)-(Aero.CL.Rotation.Takeoff/Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((Aero.Etah.Takeoff(i)*Aero.Etaqh.Takeoff*Aero.CLh)/Aero.CL.Takeoff)-(Aero.CMC4.Takeoff/Aero.CL.Takeoff))*((-MAC*Aero.Velocity.VR.Takeoff^2)/(Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-AircraftData.ZT(1)*Aero.PropThrustWeight.Takeoff))))*(Aero.Velocity.VR.Takeoff^2/Aero.Velocity.VS.Takeoff^2);
%         end
%     end
%     % Canard aircraft
% elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%     % Run for the number of data points
%     for i = 1:AircraftData.DataPoints
%         Control.TakeoffRotation(:,i) = (((((Lc(i)/MAC)*AircraftData.AreaRatio)-(Aero.CL.Rotation.Takeoff/Aero.CLc)*(MainGear.Position(1)/MAC-0.25*MAC))*((Aero.Etac.Takeoff(i)*Aero.Etaqc.Takeoff*Aero.CLc)/Aero.CL.Takeoff)-(Aero.CMC4.Takeoff/Aero.CL.Takeoff))*((-MAC*Aero.Velocity.VR.Takeoff^2)/(Aero.Velocity.VS.Takeoff^2*(MainGear.Position(1)-AircraftData.ZT(1)*Aero.ThrustWeight))))*(Aero.Velocity.VR.Takeoff^2/Aero.Velocity.VS.Takeoff^2);
%     end
% end

%% Rotation capacity required during landing flare-out

% Conventional aircraft
% if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
%    strcmp(obj.Aircraft.Type,'Bizjet') == 1
%     % Run for the number of data points
%     for i = 1:AircraftData.DataPoints
%         Control.LandingFlare(:,i) = (((((Lh(i)/MAC)*AircraftData.AreaRatio)-(Aero.CL.Rotation.Landing/Aero.CLh)*(MainGear.Position(1)/MAC-0.25*MAC))*((Aero.Etah.Landing(i)*Aero.Etaqh.Landing*Aero.CLh)/Aero.CL.Landing)-(Aero.CMC4.Landing/Aero.CL.Landing))*((-MAC*Aero.Velocity.VR.Landing^2)/(Aero.Velocity.VS.Landing^2*(MainGear.Position(1)-AircraftData.ZT(1)*Aero.ThrustWeight))))*(Aero.Velocity.VR.Landing^2/Aero.Velocity.VS.Landing^2);
%     end
%     % Canard aircraft
% elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%     % Run for the number of data points
%     for i = 1:AircraftData.DataPoints
%         Control.LandingFlare(:,i) = (((((Lc(i)/MAC)*AircraftData.AreaRatio)-(Aero.CL.Rotation.Landing/Aero.CLc)*(MainGear.Position(1)/MAC-0.25*MAC))*((Aero.Etac.Landing(i)*Aero.Etaqc.Landing*Aero.CLc)/Aero.CL.Landing)-(Aero.CMC4.Landing/Aero.CL.Landing))*((-MAC*Aero.Velocity.VR.Landing^2)/(Aero.Velocity.VS.Landing^2*(MainGear.Position(1)-AircraftData.ZT(1)*Aero.ThrustWeight))))*(Aero.Velocity.VR.Landing^2/Aero.Velocity.VS.Landing^2);
%     end
% end

%% Determine the minimum feasible stabilizing surface area
if strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1 ||...
   strcmp(obj.Aircraft.Type,'Canard') == 1
tic
    for i = 1:AircraftData.DataPoints
        % Find minimum area for each wing pos for control (matrix index)
        IdxCS = find(Control.Stall(:,i)< CGMin(i,1),1);
%         IdxCT = find(Control.TakeoffRotation(:,i)< CGMin(i,1),1);
IdxCT = 1;
%         IdxCL = find(Control.LandingFlare(:,i)< CGMin(i,1),1);
IdxCL = 1;
        % Find minimum area for each wing pos for stability (matrix index)
        IdxSN = find(Stability.StickFixedNPSM(:,i)>CGMax(i,1),1);
        IdxSM = find(Stability.StickFixedMP(:,i)>CGMax(i,1),1);
        
        if ~isempty(IdxCS) &&~isempty(IdxCT) &&~isempty(IdxCL)&&~isempty(IdxSN)&&~isempty(IdxSM)
            % Determine the limiting control and stability points given by the max
            % index since area is increasing in the matrix
            IdxControl(i,1) = max([IdxCS IdxCT IdxCL]);
            IdxStability(i,1) = max([IdxSN IdxSM]);
            % If the index matrix is empty the current wing pos can not be made feasible
        else
            IdxControl(i,1) = NaN;
            IdxStability(i,1) = NaN;
        end
        
        % Find the points where both stability and controlability are simultaneously feasible
%         if IdxControl(i) < IdxStability(i)
%             Feasible(i,1) = 1;
%         else
%             Feasible(i,1) = NaN;
%         end
%         
    end
    toc
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%     for i = 1:length(LEMACLF)
%         % Find minimum area for each wing pos for control
%         IdxCS = find(Control.Stall(:,i)< CGMin(i,1),1);
% 
%         % Find minimum area for each wing pos for stability
%         IdxSN = find(Stability.StickFixedNPSM(:,i)>CGMax(i,1),1);
% 
%         
%         if ~isempty(IdxCS)&&~isempty(IdxSN)
%             % Determine the limiting control and stability points given by the max
%             % index since area is increasing in the matrix
%             IdxControl(i,1) = max(IdxCS);
%             IdxStability(i,1) = max(IdxSN);
%             % If the index matrix is empty the current wing pos can not be made feasible
%         else
%             IdxControl(i,1) = NaN;
%             IdxStability(i,1) = NaN;
%         end
%         
%         % Find the points where both stability and controlability are simultaneously feasible
%         if IdxControl(i) < IdxStability(i)
%             Feasible(i,1) = 1;
%         else
%             Feasible(i,1) = 0;
%         end
%         
%     end
end

% create the feasible design space of indexes
% DesSpace = Feasible.*IdxStability; 
% Find the minimum feasible area
% [AreaRatioIdx LEMACIdx] = min(DesSpace);
DesSpace = max([IdxControl IdxStability],[],2);
[AreaRatioIdx LEMACIdx] = min(DesSpace);
AreaRatio.Tail= AircraftData.AreaRatio(AreaRatioIdx);   
HTArea = AreaRatio.Tail*Wing.Area;
% Corresponding CG shift and wing pos
CGMinDes = CGMin(LEMACIdx);
CGMaxDes = CGMax(LEMACIdx);
LEMACDes = LEMAC(LEMACIdx);
WingShift = LEMACDes-LEMACOrig(1);
OptimumWingPosition = Wing.Position(1)+WingShift;

%% Plot the X plot

fig3 = obj.Controller.getFigure(92);
plot(Control.Stall(:,LEMACIdx),AircraftData.AreaRatio,'b-')
hold on
% plot(Control.TakeoffRotation(:,LEMACIdx),AircraftData.AreaRatio)
% plot(Control.LandingFlare(:,LEMACIdx),AircraftData.AreaRatio)
plot(Stability.StickFixedNP(:,LEMACIdx),AircraftData.AreaRatio,'r.-')
plot(Stability.StickFixedNPSM(:,LEMACIdx),AircraftData.AreaRatio,'r-')
plot(Stability.StickFixedMP(:,LEMACIdx),AircraftData.AreaRatio,'g-')
plot([CGMin(LEMACIdx) CGMax(LEMACIdx)],[AreaRatio.Tail AreaRatio.Tail],'k-')
xlabel('x_{cg} [x/MAC]')
ylabel('S_h/S [-]')
% legend('Control','Takeoff','Landing','NP','Stability margin','Maneouvre')
legend('Control','NP','Stability margin','Maneouvre')


%% Determine the center of gravity ranges in the xplots for all the 
% wing positions or canard to wing area ratios.

% First determine the center of gravity ranges present the xplots for all
% the different wing positions and area ratios

% Define empty matrix
% XPLOTCGRANGES = zeros(length(AircraftData.AreaRatio),length(AircraftData.AreaRatio));
% 
% % Conventional aircraft
% if strcmp(obj.Aircraft.Type,'Conventional') == 1
%     
%     % Run for the number of wing positions
%     for j = 1:length(AircraftData.AreaRatio)
% 
%         % Run for the number of area ratios
%         for i = 1:length(AircraftData.AreaRatio)
% 
%             % Determine the CG ranges
%             XPLOTCGRANGES(i,j) = (min([Stability.StickFixedNPSM(i,j) Stability.StickFixedMP(i,j)])) - (max([Control.Stall(i,j) Control.TakeoffRotation(i,j) Control.LandingFlare(i,j)]));
%             
%             
%         end
% 
%     end   
%     
% % Canard aircraft    
% elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%     
%     % Run for the number of wing positions
%     for j = 1:length(AircraftData.AreaRatio)
% 
%         % Run for the number of area ratios
%         for i = 1:length(AircraftData.AreaRatio)
% 
%             % Determine the CG ranges
%             XPLOTCGRANGES(i,j) = (max(Control.Stall(i,j))) - (min(Stability.StickFixedNPSM(i,j)));
%             
%         end
% 
%     end       
%     
% % Three surface aircraft    
% elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%     
%     % Run for the number of wing positions
%     for j = 1:length(AircraftData.AreaRatio)
% 
%         % Run for the number of fixed canard-to-wing area ratios
%         for i = 1:length(AircraftData.Canard.AreaRatio)
% 
%             % Determine the CG ranges
%             XPLOTCGRANGES(j,i) = (min(Stability.StickFixedNPSM(j,i))) - (max(Control.Stall(j,i)));
% 
%         end
% 
%     end
%     
% end

%% Determine the optimum wing position for the conventional and canard 
% aircraft configurations

% % Conventional and canard configuration
% if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%    strcmp(obj.Aircraft.Type,'Canard') == 1      
% 
%     % Determine the center of gravity ranges for the different wing positions
%     % from the loading diagram
%     LOADINGCGRANGES = CGMax - CGMin;
% 
%     % Determine the optimum wing position and the minimum required area
%     % Define the iteration difference
%     if strcmp(obj.Aircraft.Type,'Conventional') == 1
%         IterDiv = 0.01;
%     elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%         IterDiv = 0.50;
%     elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%         IterDiv = 0.01;        
%     end
% 
%     % Set both initial iteration steps to 1
%     i = 1;
%     j = 1;
% 
%     % Assign initial dummy values in order to start the while loop
%     xCONTROL = 1;
%     xCGMIN = 0;
% 
%     % Run the global while loop. Each iteration represents a new position on
%     % the loading diagram
%     while abs(xCONTROL - xCGMIN) > IterDiv
% 
%         % Run the sub while loop (each iteration represents a new position on 
%         % the scissor plot)
%         while LOADINGCGRANGES(j) < XPLOTCGRANGES(i,j)
% 
%             % Add one step to the sub loop
%             i = i + 1;
% 
%         end
% 
%         % Obtain the x-location of the dominant forward center of gravity
%         % limit. 
%         % Conventional aircraft
%         if strcmp(obj.Aircraft.Type,'Conventional') == 1
%             xCONTROL = (max([Control.Stall(i,j) Control.TakeoffRotation(i,j) Control.LandingFlare(i,j)]));
%             xSTABILITY = min(Stability.StickFixedNP(i,j));
%         % Canard aircraft
%         elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%             xCONTROL = (max(Control.Stall(i,j)));    
%             xSTABILITY = min(Stability.StickFixedNP(i,j));            
%         end
% 
%         % Obtain the x-location of the CGmin value, this has to match with the
%         % dominant forward cg location
%         xCGMIN = CGMin(j);
% 
%         % Add one step to the global loop
%         j = j + 1;
%         
%         if j>18
%             a = xCONTROL - xCGMIN
%             keyboard
%         end
%     end
    
% Three-Surface configuration    
% elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%     
%     % Obtain the LEMAC and the MAC
%     [MAC,LEMAC] = Wing.meanAeroChord;
%     LEMAC = LEMAC(1);
%     
%     % Calculate CGMin and CGMax w.r.t. LEMAC and MAC
%     CGMin = (CGMin-LEMAC)/MAC;
%     CGMax = (CGMax-LEMAC)/MAC;
%     
%     % Determine the center of gravity ranges for the different wing positions
%     % from the loading diagram
%     LOADINGCGRANGES = CGMax - CGMin;    
%    
%     % Define empty vector
%     MinimumAreaRatio = zeros(length(AircraftData.Canard.AreaRatio),1);
%     
%     % Run for the number of ScS area ratios
%     for i = 1:length(AircraftData.Canard.AreaRatio)
%         
%         j = 1;
%         while LOADINGCGRANGES < XPLOTCGRANGES(j,i)
%             j = j + 1;
%         end
%         
%     % Determine the area ratio
%     MinimumAreaRatio(i) = AircraftData.AreaRatio(j);
%         
%     end
%     
% end    

% Optimum i Location
% OptimumI = j;
% 
% %% Define the optimum wing position and the minimum required area
% % Conventional aircraft
% if strcmp(obj.Aircraft.Type,'Conventional') == 1
%     
%     % Minimum required tail to wing area ratio
%     AreaRatio.Tail = AircraftData.AreaRatio(i);
%     
%     % Minimum required tail area
%     MinimumArea = AreaRatio.Tail*WingArea;
%     
%     % Define the optimum LEMAC / Lf position
%     OptimumLEMACLF = LEMACLF(j);   
%      
%     % Calculate the final CG range
%     FinalCGRange = XPLOTCGRANGES(i,j);
% 
%     % Calculte the final x-location of the dominant control limit
%     xSTABILITY = xCONTROL + FinalCGRange;
%     
% % Canard aircraft    
% elseif strcmp(obj.Aircraft.Type,'Canard') == 1     
% 
%     % Minimum required canard to wing area ratio
%     AreaRatio.Canard = AircraftData.AreaRatio(i);
%     
%     % Minimum required tail area
%     MinimumArea = AreaRatio.Canard*WingArea;
%     
%     % Define the optimum LEMAC / Lf position
%     OptimumLEMACLF = LEMACLF(j);   
%     
%     % Calculate the final CG range
%     FinalCGRange = XPLOTCGRANGES(i,j);
% 
%     % Calculte the final x-location of the dominant stability limit
%     xSTABILITY = xCONTROL - FinalCGRange;
% 
% % Three-Surface aircraft    
% elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
%     
%     % Define the minimum tail to wing area ratios for all the canard to
%     % wing area ratios
%     AreaRatio.Tail = MinimumAreaRatio;
%     
%     % Maintain all the initial canard area ratios
%     AreaRatio.Canard = AircraftData.Canard.AreaRatio;
%             
% end
% 
% % Obtain the default wing  LEMAC / Lf locataion
% Wing = obj.Aircraft.findPart('MainWing');
% 
% % Obtain the wing MAC and LEMAC
% [~,LEMAC] = Wing.meanAeroChord;
% LEMAC = LEMAC(1);
% 
% % Define the default wing position
% DefaultWing = LEMAC / Fuselage.Length;
% 
% %% Define parameters which applies to all plots
% 
% LabelFontSize = 16;
% LabelFontWeight = 'bold'; % normal or bold
% TextFontSize = 16;
% LineWidth = 1.5;
% LineColor = 'k';
% PointColor = 'kx';
% LineStyle = 'k-.';
% PointSize = 5;
% NumberPosition = 60;
% 
% %% Plot the optimum wing position plot
% if AircraftData.ShowFigures == 1
% 
%     % Conventional and canard aircraft
%     if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%        strcmp(obj.Aircraft.Type,'Canard') == 1  
%    
%         fileName = 'Optimum Wing Position.jpg';
% 
%         % Define the plot window size
%         ScreenSize = get(0,'ScreenSize');
%         ScreenWidth = ScreenSize(3);
%         WindowWidth = ScreenSize(3)/2;
%         Position = [ScreenWidth/4 ((ScreenSize(4)-WindowWidth))/2 WindowWidth WindowWidth];
% 
%         % Define the optimum wing location text string
%         OptimumWingText = sprintf('LEMAC / L_f = %1.3f',OptimumLEMACLF);
%         DefaultWingText = sprintf('LEMAC / L_f = %1.3f',DefaultWing);
%         OptimumText = 'OPTIMUM';
%         DefaultText = 'DEFAULT';
% 
%         fig1 = figure();
%         plot(CGMin,LEMACLF,LineColor,'LineWidth',LineWidth)
%         hold on
%         plot(CGMax,LEMACLF,LineColor,'LineWidth',LineWidth)
%         plot([CGMin(floor(length(CGMin)/2)) CGMax(floor(length(CGMax)/2))],[DefaultWing DefaultWing],LineColor,'LineWidth',LineWidth)
%         plot([min(CGMin) CGMax(floor(length(CGMax)/2))],[DefaultWing DefaultWing],LineColor,'LineWidth',LineWidth)
%         plot([CGMin(j) CGMax(j)],[OptimumLEMACLF OptimumLEMACLF],LineColor,'LineWidth',LineWidth)
%         plot([min(CGMin) CGMin(j)],[OptimumLEMACLF OptimumLEMACLF],LineColor,'LineWidth',LineWidth)
%         plot(CGMax(j),OptimumLEMACLF,PointColor,'LineWidth',PointSize)
%         plot(CGMin(j),OptimumLEMACLF,PointColor,'LineWidth',PointSize)
%         plot(CGMax(floor(length(CGMax)/2)),DefaultWing,PointColor,'LineWidth',PointSize)
%         plot(CGMin(floor(length(CGMin)/2)),DefaultWing,PointColor,'LineWidth',PointSize)
%         plot([CGMax(j) CGMax(j)],[min(LEMACLF) OptimumLEMACLF],LineStyle,'LineWidth',LineWidth)
%         plot([CGMin(j) CGMin(j)],[min(LEMACLF) OptimumLEMACLF],LineStyle,'LineWidth',LineWidth)
%         plot(CGMax(j),min(LEMACLF),PointColor,'LineWidth',PointSize)
%         plot(CGMin(j),min(LEMACLF),PointColor,'LineWidth',PointSize)
%         hold off
%                 
%         % Add text to the plot
%         PositionDefaultText = [(CGMin(floor(length(CGMin)/2))+CGMax(floor(length(CGMax)/2)))/2-0.1 (DefaultWing + (LEMACLF(1) - LEMACLF(end))*2.5/100)];
%         PositionOptimumText = [(xCONTROL + xSTABILITY)/2-0.1 (OptimumLEMACLF + (LEMACLF(1) - LEMACLF(end))*2.5/100)];
%         PositionDefaultWingText = [min(CGMin) + 0.1*(max(CGMax) - min(CGMin)) (DefaultWing - (LEMACLF(1) - LEMACLF(end))*2.5/100)];
%         PositionOptimumWingText = [min(CGMin) + 0.1*(max(CGMax) - min(CGMin)) (OptimumLEMACLF - (LEMACLF(1) - LEMACLF(end))*2.5/100)];
%         text(PositionDefaultText(1),PositionDefaultText(2),DefaultText,'FontSize',TextFontSize)
%         text(PositionOptimumText(1),PositionOptimumText(2),OptimumText,'FontSize',TextFontSize)
%         text(PositionDefaultWingText(1),PositionDefaultWingText(2),DefaultWingText,'FontSize',TextFontSize)
%         text(PositionOptimumWingText(1),PositionOptimumWingText(2),OptimumWingText,'FontSize',TextFontSize)
% 
%         % Define the plot parameters
%         grid on
%         axis([min(CGMin) max(CGMax) min(LEMACLF) max(LEMACLF)])
%         xlabel('x_{cg} w.r.t. LEMAC / MAC[-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
%         ylabel('LEMAC / L_f [-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
%         set(fig1,'OuterPosition',Position,'visible','on');
%         
%         % Save the loading diagram plots
%         saveas(fig1,fullfile(AircraftData.dirName, fileName))      
% 
%     end
%     
% end
% 
% %% Plot the xPlot
% if AircraftData.ShowFigures == 1   
% 
%     % Conventional and canard aircraft
%     if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%        strcmp(obj.Aircraft.Type,'Canard') == 1 
% 
%         % Start new window
%         fig2 = figure();
%         
%         fileName = 'XPLOT.jpg';
% 
%         % Define the y-axis values for the x-plot
%         Yvalues = AircraftData.AreaRatio*WingArea;
% 
%         % Plot the cg limitations which apply to all configurations
%         if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%            strcmp(obj.Aircraft.Type,'Canard') == 1 || ...
%            strcmp(obj.Aircraft.Type,'ThreeSurface') == 1 
% 
%             % Plot the cg limitations for the corresponding optimum wing location
%             hold on            
%             plot(Stability.StickFixedNP(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
%             plot(Stability.StickFixedNPSM(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
%             plot(Control.Stall(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
% 
%         end
% 
%         % Plot the cg limitations which apply to the conventional aircraft and
%         % canard aircraft
%         if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%            strcmp(obj.Aircraft.Type,'Canard') == 1
% 
%             % Plot the cg limitations for the corresponding optimum wing location
%             hold on            
%             if strcmp(obj.Aircraft.Type,'Conventional') == 1 
%                 plot(Stability.StickFixedMP(:,j),Yvalues,LineColor,'LineWidth',LineWidth)                
%                 plot(Control.LandingFlare(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
%                 plot(Control.TakeoffRotation(:,j),Yvalues,LineColor,'LineWidth',LineWidth) 
%             end
% 
%         end
% 
%         % Plot the remaining cg limitations which only apply to conventional
%         % aircraft
%         if strcmp(obj.Aircraft.Type,'Conventional') == 1
% 
%             % Plot the cg limitations for the corresponding optimum wing location
%             hold on            
%             plot(Dynamic.SP.AFT(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
%             plot(Dynamic.SP.FWD(:,j),Yvalues,LineColor,'LineWidth',LineWidth)
% 
%         end
% 
%         % Define configuration dependent plot parameters
%         % Conventional aircraft
%         if strcmp(obj.Aircraft.Type,'Conventional') == 1
%             xMin = min(min([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j) Control.LandingFlare(:,j) Dynamic.SP.AFT(:,j) Dynamic.SP.FWD(:,j)]));
%             xMax = max(max([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j) Control.LandingFlare(:,j) Dynamic.SP.AFT(:,j) Dynamic.SP.FWD(:,j)]));
%                         
%             % Plot text
% %             text(Stability.StickFixedNP(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
% %             text(Stability.StickFixedNPSM(NumberPosition,j),Yvalues(NumberPosition),'2,4','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
% %             text(Control.Stall(NumberPosition,j),Yvalues(NumberPosition),'3','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
% % %             text(0.7,60,'4','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
% %             text(Control.TakeoffRotation(NumberPosition,j),Yvalues(NumberPosition),'5','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
% %             text(Dynamic.SP.AFT(NumberPosition,j),Yvalues(NumberPosition),'7','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
% %             text(Dynamic.SP.FWD(NumberPosition,j),Yvalues(NumberPosition),'8','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
% %             text(Control.LandingFlare(NumberPosition,j),Yvalues(NumberPosition),'6','FontSize',TextFontSize,'FontWeight',LabelFontWeight)   
% % 
% %             YLabelText = 'Horizontal Stabilizer Surface Area [m^2]';
% %             hleg = legend('1. Stick-Fixed NP','2. Stick-Fixed NP - SM','3. Control Stall','4. Stick-Fixed MP','5. Take-off Rotation','6. Landing Flare','7. SP-AFT','8. SP-FWD');
% %             if xMin < -2
% %                 xMin = -2;
% %             end
%             
%         % Canard aircraft
%         elseif strcmp(obj.Aircraft.Type,'Canard') == 1
%             xMin = min(min([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j)]));
%             xMax = max(max([Stability.StickFixedNP(:,j) Stability.StickFixedNPSM(:,j) Control.Stall(:,j) Stability.StickFixedMP(:,j) Control.TakeoffRotation(:,j)]));
%             
%             % Plot text
% %             text(Stability.StickFixedNP(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
%             text(Stability.StickFixedNPSM(NumberPosition,j),Yvalues(NumberPosition),'2','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
%             text(Control.Stall(NumberPosition,j),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
%             
%             YLabelText = 'Canard Surcace Area [m^2]'; 
%             hleg = legend('1 Stick-Fixed NP - SM','2 Control Stall');        
%             if xMin < -2
%                 xMin = -2;
%             end    
%         end
% 
%         if strcmp(obj.Aircraft.Type,'Canard') == 1
%             plot([-3 xCONTROL],[MinimumArea MinimumArea],LineColor,'LineWidth',LineWidth)
%         else
% %             plot([xMin xCONTROL],[MinimumArea MinimumArea],'r-','LineWidth',LineWidth)
% %             plot([xCONTROL xSTABILITY],[MinimumArea MinimumArea],'r','LineWidth',LineWidth)
%         end
%             
%         plot(xCONTROL,MinimumArea,PointColor,'LineWidth',PointSize)
%         plot(xSTABILITY,MinimumArea,PointColor,'LineWidth',PointSize)
%         plot(xCONTROL,0,PointColor,'LineWidth',PointSize)
%         plot(xSTABILITY,0,PointColor,'LineWidth',PointSize)
%         plot([xCONTROL xCONTROL],[0 MinimumArea],LineStyle,'LineWidth',LineWidth)
%         plot([xSTABILITY xSTABILITY],[0 MinimumArea],LineStyle,'LineWidth',LineWidth) 
%         hold off
%         
%         % Define the plot parameters
%         grid on
%         if strcmp(obj.Aircraft.Type,'Canard') == 1
%             axis([-3 0.5 0 WingArea])
%         else
%             axis([xMin xMax 0 WingArea])
%         end
%         xlabel('x_{cg} w.r.t. LEMAC / MAC[-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
% %         ylabel(YLabelText,'FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
% %         set(hleg,'Location','NorthEastOutside','FontSize',LabelFontSize)
% %         set(fig2,'OuterPosition',Position,'visible','on');
% %         
% %         % Save the loading diagram plots
% %         saveas(fig2,fullfile(AircraftData.dirName,fileName))  
%     end
%     
% end
% %% Define the optimum wing position
% 
% % Conventional aircraft
% if strcmp(obj.Aircraft.Type,'Conventional') == 1
% 
%     % Define the optimum wing position
%     OptimumWingPosition = Wing.Position(1) - (DefaultWing - OptimumLEMACLF)*Fuselage.Length;
% 
% % Canard aircraft    
% elseif strcmp(obj.Aircraft.Type,'Canard') == 1 
% 
%     % Define the optimum wing position
%     OptimumWingPosition = Wing.Position(1) - (DefaultWing - OptimumLEMACLF)*Fuselage.Length;
% 
% % Three-Surface aircraft    
% elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
% 
%     % Define the optimum wing position
%     OptimumWingPosition = Wing.Position(1);
% 
% end
% 
% %% Determine the aerodynamic centers of the aircraft corresponding to the 
% % optimum wing position
% 
% % Define the final aerodynamic center values for the conventional and
% % canard aircraft, where the wing position is optimized
% if strcmp(obj.Aircraft.Type,'Conventional') == 1 || ...
%    strcmp(obj.Aircraft.Type,'Canard') == 1     
% 
%     Aero.XAC.FUSnose.Cruise = Aero.XAC.FUSnose.Cruise(OptimumI);
%     Aero.XAC.WingFuselage.Cruise = Aero.XAC.WingFuselage.Cruise(OptimumI);
%     Aero.XAC.Aircraft.Cruise = Aero.XAC.Aircraft.Cruise(OptimumI);
%     Aero.XAC.FUSnose.Landing = Aero.XAC.FUSnose.Landing(OptimumI);
%     Aero.XAC.Aircraft.Landing = Aero.XAC.Aircraft.Landing(OptimumI);
% 
% end

end
function run(obj)
%% HORIZONTAL TAIL SIZING AND HANDLING QUALITIES OPTIMIZATION MODULE

%------------------------GENERAL DESCRIPTION------------------------------%
% This module performs an optimization to achieve level 1 short period
% handling qualities (as specified in MIL-F-8785C), by using a modified 
% Routh-Hurwitz criterion, while minimizing the tailplane drag and
% weight. The geometrical design variables involved are only two:
% taiplane area and wing longitudinal position. This is due to the methods
% used to computed the objective functions, which pose sensitivity
% problems and therefore prevent the use of more design variables. The bulk
% of the methodology is implemented in the NonLinConstraints.m file, where
% the flight dynamics model, stability augmentation system design and
% modified Routh-Hurwitz criterion are found. The optimization itself
% happens in two steps: the first optimization finds a feasible initial
% design vector, while the second on actually optimized the configuration.
% If the initial configuration is found to satisfy the chosen level of
% handling qualities already, then the preliminary optimization may be
% skipped.
%-------------------------------------------------------------------------%

%---------------------------REQUIRED INPUT--------------------------------%

% The module, in its present form, needs input from several other modules,
% plus user-specified input in the Initiator settings file. The main other
% modules involved are: HorizontalStabilityEstimation,
% ParasiticDragEstimation, InertiaEstimation. In terms of user-specified
% input, the following are required: minimum Control Anticipation Parameter
% (CAP), minimum short period Damping Ratio (zeta), chosen methodology for
% optimization (1 - Pure geometrical optimization, 2 - Stability
% augmentation using Linear Quadratic Regulator, 3 - Stability augmentation
% using full state feedback, or classical control design). Note that the
% choice of the methodology implies a different size of design vector. For
% optimal handling qualities use LQR (2), for precision in pole placement use
% CCD (3), while for low minimum damping ratios and/or CAP and fast
% optimization use Unaugmented (1). In terms of computational time LQR is
% the most expensive, followed by CCD and Unaugmented.

%------------------------ANALYZING THE RESULTS----------------------------%

% The results are stored in a structure, where all the useful data is
% available. To have a visualization of the achieved CAP and final
% configurations, decomment the lines marked below (the computational time
% will increase).


%-------------------RECOMMENDATIONS FOR IMPROVEMENT-----------------------%

% THe most important modification that could be implemented is with respect
% to the objective functions. Using more refined methods to evaluate the
% horizontail tailplane weight and rag would enhance the accuracy of the
% methodology, however the computational time must be always borne in mind.
% The goal would be then to find a way to include better analysis methods
% in an efficient manner, as to avoid excessive increase in the run time of
% the module.

% For any question regarding the module, please feel free to write to
% cosenzadario@gmail.com

%  Written by: Dario Cosenza (06/12/2016)

%------------------------IMPLEMENTATION-----------------------------------%

%% Obtain required data from the Initiator - modules + user-specified input

[AircraftData,Aero] = DataCollect(obj);

%% Call Tail and Wing - required for input and later analysis of the results

Tail = obj.Aircraft.findPart('HorizontalTail');
Wing = obj.Aircraft.findPart('MainWing');
Fuselage = obj.Aircraft.findPart('Fuselage');

%% Determine whether to include Artifical Stability or not - user input

if AircraftData.Method == 1
    LQR = false;
    CCD = false;
elseif AircraftData.Method == 2
    LQR = true;
    CCD = false;
elseif AircraftData.Method == 3
    LQR = false;
    CCD = true;
end

%% Calculate Initial Weight and Drag - Used for scaling the objective functions

xorig = [Tail.Span^2/Tail.Area Tail.Area Tail.SweepsLE Wing.Position(1) Tail.Tapers];
HTOrig = HTplanform(xorig,obj,LQR,CCD);
HTWeight0 = AircraftData.WeightResults.Parts.HorizontalStabiliser.Mass;
[CDf0,CDi0] = DragCalc(obj,HTOrig,Aero,AircraftData);


%% Initialize the optimization - definition of number of design variables

if LQR
    x0 = [1     1    0.5   1    1];
    lb = [0.5   0.97  0.05  0.1 0.1];
    ub = [2     1.1  100   100  100];
elseif CCD
    x0 = [1   1      1    10];
    lb = [0.5   0.97  -100  -100];
    ub = [2     1.1   0  0];
else
    x0 = [1    1];
    lb = [0.5  0.93];
    ub = [2    1.1];
end

%% Desired value of the objective function (normalized)
goal = [0.9 0.9 0.9];
%% Relative weight of each goal, in this case they are equal
weight = abs(goal);
%% Declare options for Fmincon & FgoalAttain

optionsFmincon = optimoptions('fmincon','Algorithm','sqp','Display','final','DiffMinChange',...
          0.01,'DiffMaxChange', 0.15, 'TolCon', 1e-2,'TolFun',1e-3,'TolX',1e-5,'MaxFunEvals',150);
optionsFgoalAttain = optimoptions('fgoalattain','Display','final','DiffMinChange',...
          0.01,'DiffMaxChange', 0.15, 'TolCon', 1e-3,'TolFun',1e-6,'TolX',1e-7,'MaxFunEvals',150);
      
%% Run the preliminary optimization with no objective function to find an initial feasible point 

[x_initial,~,~,~] = fmincon(@(x)0,x0,[],[],[],[],lb,ub,@(x)NonLinConstraints(x,obj,Aero,AircraftData,LQR,CCD),optionsFmincon);
%% Run the main optimization using the initial design vector which satisfies the constraints (x_initial)

[x,fval,attainfactor,exitflag] = fgoalattain(@(x)objective(x,obj,Aero,AircraftData,CDf0,CDi0,HTWeight0,LQR,CCD),x_initial,goal,weight,[],[],[],[],lb,ub,@(x)NonLinConstraints(x,obj,Aero,AircraftData,LQR,CCD),optionsFgoalAttain);


%% Analysis of the final design
% Final design vector
X(1) = (Tail.Span^2/Tail.Area);
X(2) = x(1)*Tail.Area;
X(3) = Tail.SweepsLE;
X(4) = x(2)*Wing.Position(1);
X(5) = Tail.Tapers;
% Create structure that contains all the geometrical variables of HT
HTCAP = HTplanform(X,obj,LQR,CCD);
% Obtain the aerodynamic data required for the final analysis
[Aero] = AeroParam(obj,Aero,AircraftData,HTCAP);

%% Calculation of final Aero Stability and Control Derivatives - Roskam Book VI
[Derivatives,Aero] = DerivativesEstimation(obj,Aero,AircraftData,HTCAP);
[LTI] = FindDynamics(obj,Derivatives,AircraftData,Aero);
if LQR || CCD
    [Ac, K] = SASdesign(obj,LTI,x,LQR,CCD);
    [Wn,zeta,e_opt] = damp(Ac);
    CAP = (Aero.Gravity*max(Wn)^2*LTI.Longitudinal.Ttheta2)/(Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise);
    damping = zeta(1);
else
    sys = ss(LTI.ShortPeriod.A, LTI.ShortPeriod.B, LTI.ShortPeriod.C, LTI.ShortPeriod.D);%,'OutputName',states);
    [Wn,zeta,e_opt] = damp(sys);
    damp(sys)
    CAP = (Aero.Gravity*max(Wn)^2*(LTI.Longitudinal.Ttheta2))/(Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise);
    damping = zeta(1);
end

%% Write Module Results

obj.Results.HTail = HTCAP;
obj.Results.Damping = damping;
obj.Results.frequency = Wn;
obj.Results.eigenvalues = e_opt;
obj.Results.CAP = CAP;
if LQR || CCD
    obj.Results.Gains = [K(1) K(2)];
else
    obj.Results.Gains = [0 0];
end

%% Write final objective functions values
CDf0_final = fval(1)*CDf0;
CDi_final = fval(2)*CDi0;
Weight_final = fval(3)*HTWeight0;

obj.Results.weight = Weight_final;
obj.Results.induced = CDi_final;
obj.Results.parasitic = CDf0_final;

%% Write module inputs for geometry estimation
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);
% Determine how much the wing has been shifted from its original location
WingShift = HTCAP.Wing.Apex - Wing.Position(1);
% Move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;
%% Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)

armLength = HTCAP.MAC_QCposition(1) - (LEMAC + 0.25*MAC);
MI.HTVolumeCoeff = (HTCAP.Area*armLength)/(MAC*obj.Aircraft.Reference.Area);
MI.MainWingXPosition = HTCAP.Wing.Apex/Fuselage.Length;
MI.HTAspectRatio = HTCAP.AR;
MI.HTTaper = HTCAP.Taper;
obj.Controller.writeModuleInput('GeometryEstimation',MI);


HorizontalStabilizer = obj.Aircraft.findPart('HorizontalTail');
    
%% Apply changes to the tail
HorizontalStabilizer.Span = HTCAP.Span;
HorizontalStabilizer.Area = HTCAP.Area;
HorizontalStabilizer.RootChord = HTCAP.RootChord; 
HorizontalStabilizer.Tapers = HTCAP.Taper;
HorizontalStabilizer.SweepsLE = HTCAP.SweepsLE;


%-----------------------VISUALIZATION OF THE RESULTS----------------------%
%% Decomment the following lines to obtain a visualization of CAP and final configurations

%% Compute the dynamics of the Initial configuration
% [AeroInit] = AeroParam(obj,Aero,AircraftData,HTOrig);
% %% Calculation of Aero Stability and Control Derivatives - Roskam Book VI
% [DerivativesInit,AeroInit] = DerivativesEstimation(obj,AeroInit,AircraftData,HTOrig);
% [LTIInit] = FindDynamics(obj,DerivativesInit,AircraftData,AeroInit);
% sysInit = ss(LTIInit.ShortPeriod.A, LTIInit.ShortPeriod.B, LTIInit.ShortPeriod.C, LTIInit.ShortPeriod.D);%,'OutputName',states);
% [WnInit,zetaInit,e_init] = damp(ssysInit);
% damp(sysInit)
% CAPInit = (Aero.Gravity*WnInit(1)^2*(LTIInit.Longitudinal.Ttheta2))/(Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise);
% dampingInit = zetaInit(1);

%% Determination of the achieved HQ levels

%     level = 5;
%     % check level 1
%     if CAP >= 0.085
%         if CAP <= 3.6
%             if damping >= 0.3
%                 if damping <=2
%                         level = 1;
%                 end
%             end
%         end
%     end
%     % check level 2
%     if level == 5
%         if CAP >= 0.038
%             if CAP <= 10
%                 if damping >= 0.2
%                     if damping <=2
%                             level = 2;
%                     end
%                 end
%             end
%         end
%     end
% 
%     % check level 3 or 4
%     if level == 5
%         if damping >= 0.15
%                 level = 3;
%         else    
%                 level = 4;
%         end
%     end
% disp('Control anticipation parameter and short period damping ratio requirements')
% disp('Flight phase category B')
% disp('Level:')
% disp(level)    
%     
% %% CAP figure
% fig = obj.Controller.getFigure(86);
% set(fig,'Name','CAP');
% clf
% loglog(damping,CAP,'ob')
% hold on
% loglog(dampingInit,CAPInit,'or')
% axis([0.1 10 0.01 10]);
% grid on 
% annotation('line',[0.2 0.2],[0.1095 0.9119],'Color','r','LineStyle','--','LineWidth',2); % red =level 3
% % Create outer rectangle
% annotation('rectangle',...
%     'Position',[0.2474 0.2619 0.3865 0.6571],'EdgeColor','c','LineStyle','--','LineWidth',2);       % Cyan = level 2
% % Create inner rectangle
% annotation('rectangle',...
%     'Position',[0.3153 0.3619 0.3186 0.4405],'EdgeColor','g','LineStyle','--','LineWidth',2);       % green = level 1
% ylabel('CAP [1/(g s^2)]');  
% xlabel('short period damping ratio [-]');
% title('Flight Phase Category B CAP and short period damping ratio requirements');
% legend('Optimized Aircraft','Original Aircraft')
% 
% %% Obtain Planform for new tailplane
% x_coord = HTCAP.Outline(:,1);
% y_coord = HTCAP.Outline(:,2);
% % Mirror the planform - new tailplane
% x_coordleft = HTCAP.OutlineLeft(:,1);
% y_coordleft = HTCAP.OutlineLeft(:,2);
% 
% %% Obtain Planform for old tailplane
% Xxplot = [Tail.Span^2/Tail.Area Tail.Area Tail.SweepsLE Wing.Position(1) Tail.Tapers];
% HTplot = HTplanform(Xxplot,obj,LQR,CCD);
% x_coordXplot = HTplot.Outline(:,1);
% y_coordXplot = HTplot.Outline(:,2);
% % Mirror the planform - old taiplane
% x_coordXplotleft = HTplot.OutlineLeft(:,1);
% y_coordXplotleft = HTplot.OutlineLeft(:,2);
% 
% %% Generate the Initial and Optimized Wing planform
% 
% x_coordInitialWing = [Wing.Position(1);
%                       Wing.Position(1)+Wing.SectionPositions(2)*Wing.Span/2*tand(Wing.SweepsLE(1));
%                       Wing.Position(1)+Wing.Span/2*tand(Wing.SweepsLE(1));
%                       Wing.Position(1)+Wing.Span/2*tand(Wing.SweepsLE(1))+Wing.RootChord*Wing.Tapers(2)*Wing.Tapers(1);
%                       Wing.Position(1)+Wing.SectionPositions(2)*Wing.Span/2*tand(Wing.SweepsLE(1))+Wing.RootChord*Wing.Tapers(1);
%                       Wing.Position(1)+Wing.RootChord;
%                       Wing.Position(1)];
% y_coordInitialWing = [0;
%                       Wing.SectionPositions(2)*Wing.Span/2;
%                       Wing.Span/2;
%                       Wing.Span/2;
%                       Wing.SectionPositions(2)*Wing.Span/2;
%                       0;
%                       0];
% x_coordOptWing  =   [x(2)*Wing.Position(1);
%                      x(2)*Wing.Position(1)+Wing.SectionPositions(2)*Wing.Span/2*tand(Wing.SweepsLE(1));
%                      x(2)*Wing.Position(1)+Wing.Span/2*tand(Wing.SweepsLE(1));
%                      x(2)*Wing.Position(1)+Wing.Span/2*tand(Wing.SweepsLE(1))+Wing.RootChord*Wing.Tapers(2)*Wing.Tapers(1);
%                      x(2)*Wing.Position(1)+Wing.SectionPositions(2)*Wing.Span/2*tand(Wing.SweepsLE(1))+Wing.RootChord*Wing.Tapers(1);
%                      x(2)*Wing.Position(1)+Wing.RootChord;
%                      x(2)*Wing.Position(1)];
% y_coordOptWing =  y_coordInitialWing;
% y_coordleftWing    = -y_coordInitialWing;
% 
% 
% %% Plot the optimized planform for comparison
% fig = obj.Controller.getFigure(85);
% plot(x_coord,y_coord,'r','linewidth',1.5);grid on;axis equal;
% hold on
% plot(x_coordXplot,y_coordXplot,'k','linewidth',1.5)
% plot(x_coordOptWing,y_coordOptWing,'r','linewidth',1.5)
% plot(x_coordInitialWing,y_coordInitialWing,'k','linewidth',1.5)
% plot(x_coordleft,y_coordleft,'r','linewidth',1.5)
% plot(x_coordXplotleft,y_coordXplotleft,'k','linewidth',1.5)
% plot(x_coordOptWing,y_coordleftWing,'r','linewidth',1.5)
% plot(x_coordInitialWing,y_coordleftWing,'k','linewidth',1.5)
% title('Horizontal Tail Planform and Wing Position Optimization')
% legend('Optimized Aircraft','Original Aircraft','Location','NorthEast')
% xlabel('Fuselage Position (X) [m]')
% ylabel('Spanwise Position (Y) [m]')



run@DesignModule(obj);
end


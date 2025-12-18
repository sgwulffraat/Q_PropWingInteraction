function [Planform] = TSAOptimization(obj,Aero,Aircraft,AreaRatio,Control,Dir,Planform,Stability)
%--------------------------------------------------------------------------
% This MATLAB script optimizes the feasible stabilizing surface area ratio 
% combinations for a three-surfacea aircraft configuration. In the
% DependentVariables.m file an initial vector of canard to wing area ratios
% is assumed. In the x-plot the corresponding minimum required horizontal
% stabilizer area ratios are calculated. Every corresponding combination of
% area ratios is a feasible design point. In this scrips an additional
% constraint is added to determine the optimum design point. The optimum
% design point is the combination which results in the lowest induced drag
% during cruise conditions.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Obtain aircraft parts and obtain the aircraft input and write airfoil 
% files to the AVL directory.

% Obtain the required parts
Tail = obj.Aircraft.findPart('HorizontalTail');
Canard = obj.Aircraft.findPart('Canard');
Wing = obj.Aircraft.findPart('MainWing');

% Obtain the aircraft geometry
[Input,airfoilList,~] = createInput(obj,Dir);

% Write the airfoils to the AVL folder
WriteAirfoils(obj,airfoilList,Aircraft,Dir);

% Obtain the wing area
WingArea = Wing.surfaceArea/2;

% Obtain the LEMAC and the MAC
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

% Obtain the Class2WeightEstimation results
Class2Results = obj.Controller.getModuleResults('Class2WeightEstimation');

%% Write the AVL input file

% Create the input files for AVL for the number of ScS ratios
for i = 1:length(Aircraft.Canard.AreaRatio) 
          
    % Define the tail root section
    Input.Surface(2).Section(1).Chord = Planform.Tail.RootChord(i);

    % Define the tail tip section
    TailSweepQC = Planform.Tail.Sweep(0.25);
    Input.Surface(2).Section(2).Position(1) = Tail.Position(1) + 0.25*Planform.Tail.RootChord(i)-0.25*Planform.Tail.TipChord(i)+(Planform.Tail.Span(i)/2*sind(TailSweepQC));
    Input.Surface(2).Section(2).Position(2) = Planform.Tail.Span(i)/2;
                                        
    Input.Surface(2).Section(2).Chord = Planform.Tail.TipChord(i);

    % Define the canard root section
    Input.Surface(3).Section(1).Chord = Planform.Canard.RootChord(i);

    % Define the canard tip section
    CanardSweepQC = Canard.Sweeps(0.25);
    Input.Surface(3).Section(2).Position(1) = Canard.Position(1) + 0.25*Planform.Canard.RootChord(i)-0.25*Planform.Canard.TipChord(i)+(Planform.Canard.Span(i)/2*sind(CanardSweepQC(1)));
    Input.Surface(3).Section(2).Position(1) = Planform.Canard.Span(i)/2;
                                            
    Input.Surface(3).Section(2).Chord = Planform.Canard.TipChord(i);
    
    % Define AVLInput dependent parameters
    FileName = sprintf('%s_%s_%i.avl',Aircraft.RandomString,obj.Aircraft.Name,i);
    GroundEffect = 0;
    Mach = Aero.Mach.Cruise;
    Altitude = 0;
    TailIncidence = 0;
    CanardIncidence = 0;
    WingIncidence = 0;
        
    % Create the input
    AVLInput(obj,Aircraft,Altitude,CanardIncidence,Dir,FileName,GroundEffect,Input,Mach,TailIncidence,WingIncidence)
    
end

%% Create AVL key file and run AVL

% Define empty vector
CD = zeros(length(Aircraft.Canard.AreaRatio),1);

% Run for the number of ScS area ratios
for i = 1:length(Aircraft.Canard.AreaRatio)    
    
    % Define AVLRun dependent variables
    Elevator = 0;
    Flap = 0;
    OutputFormat = 'StabilityDerivatives';
    Slat = 0;
    AOA = 1;
    FileName = sprintf('%s_%s_%i.avl',Aircraft.RandomString,obj.Aircraft.Name,i);
    TrimCase = 'alpha';
    CL = 0;
    
    % Write .key file and run AVl
    [OutputFile] = AVLRun(obj,Aero,Aircraft,AOA,CL,Dir,Elevator,FileName,Flap,OutputFormat,Slat,TrimCase);
        
    % Move to AVL directory
    cd(Dir.AVLDir)
        
    % Read in the strip data output from AVL
    pat = '\s+';
    CDData = fileread(OutputFile);
    CDDataSplit = regexp(CDData,pat,'split');

    % Obtain the wing lift coefficient
    CDLocation = 104;

    % Multiply the semi wing CL by two to obtain the total CL
    CD(i) = str2double(CDDataSplit(CDLocation))*2; 
    
    % Delete .txt and .key files
    delete('*.txt')
    delete('*.key')    
        
end

% Delete .dat and .avl files
delete('*.dat')
delete('*.avl')

% Move back to home directory
cd(Dir.HomeDir)   

%% Determine the design point which results in the lowest induced drag 
% during cruise conditions

% Determine the minimum CD value
MinCD = min(CD);

% Multiply CD and MinCD by four so the difference between the numbers
% becomes larger. This makes finding the optimum aircraft shape easier
CD = CD*4;
MinCD = MinCD*4;

% Determine the aircraft number
i = 1;
iterDiv = 0.001;
while abs(MinCD - CD(i)) > iterDiv
    i = i + 1;
end

%% Define the optimum horizontal stabilizer and canard area ratios

% Determine the optimum area ratio
AreaRatio.Tail = AreaRatio.Tail(i);
AreaRatio.Canard = AreaRatio.Canard(i);

%% Redesign the horizontal stabilizer planform

% Calculate the initial tail area
TailArea = Tail.surfaceArea/2;

% Calculate the initial tail aspect ratio
TailAspectRatio = Tail.Span^2/TailArea;

% Keep the initial taper ratio and the initial aspect ratio, all other
% parameters will follow.
Planform.Tail.AspectRatio = TailAspectRatio;
Planform.Tail.TaperRatio = Tail.Tapers(1);

% Determine the horizontal stabilizer area
Planform.Tail.Area = AreaRatio.Tail*WingArea;

% Maintain the initial aspect ratio which is based on the database of
% previous aircraft and is a good start point. With the new area the new
% span can be determined
Planform.Tail.Span = sqrt(Planform.Tail.Area*TailAspectRatio);

% Determine the MAC
Planform.Tail.MAC = Planform.Tail.Area / Planform.Tail.Span;

% Determine the root chord
Planform.Tail.RootChord = (2*Planform.Tail.MAC)/(1+Planform.Tail.TaperRatio);

% Determine the tip chord
Planform.Tail.TipChord = Planform.Tail.RootChord*Planform.Tail.TaperRatio;

%% Redesign the canard planform

% Obtain the wing area
WingArea = Wing.surfaceArea/2;    

% Calculate the initial tail area
CanardArea = Canard.surfaceArea/2;

% Calculate the initial tail aspect ratio
CanardAspectRatio = Canard.Span^2/CanardArea;

% Keep the initial taper ratio and the initial aspect ratio, all other
% parameters will follow.
Planform.Canard.AspectRatio = CanardAspectRatio;
Planform.Canard.TaperRatio = Canard.Tapers(1);

% Determine the horizontal stabilizer area
Planform.Canard.Area = AreaRatio.Canard*WingArea;

% Maintain the initial aspect ratio which is based on the database of
% previous aircraft and is a good start point. With the new area the new
% span can be determined
Planform.Canard.Span = sqrt(Planform.Canard.Area*CanardAspectRatio);

% Determine the MAC
Planform.Canard.MAC = Planform.Canard.Area ./ Planform.Canard.Span;

% Determine the root chord
Planform.Canard.RootChord = (2*Planform.Canard.MAC)/(1+Planform.Canard.TaperRatio);

% Determine the tip chord
Planform.Canard.TipChord = Planform.Canard.RootChord*Planform.Canard.TaperRatio;

%% Define parameters which applies to all plots

LabelFontSize = 16;
LabelFontWeight = 'bold'; % normal or bold
TextFontSize = 16;
LineWidth = 1.5;
LineColor = 'k';
NumberPosition = 60;

%% Plot the xPlot

% Obtain the minimum and maximum center of gravity location 
CGMin = Class2Results.MTOMMission.CGmin(1);
CGMax = Class2Results.MTOMMission.CGmax(1);

% Non-dimensionalize the center of gravity locations
CGMin = (CGMin-LEMAC)/MAC;
CGMax = (CGMax-LEMAC)/MAC;

% Determine the center of gravity range
CGRange = CGMax - CGMin;

% Determine the optimum area ratio
j = 1;
while (Stability.StickFixedNPSM(j,i) - Control.Stall(j,i)) > CGRange
    j = j + 1;
end

% Plot figure if required
if Aircraft.ShowFigures == 1
    
    fileName = 'XPLOT';

    % Define the y-axis values for the x-plot
    Yvalues = Aircraft.AreaRatio*WingArea;

    % Determine the plot boundaries
    xMin = min(Control.Stall(:,i));
    xMax = max(max([Stability.StickFixedNP(:,i) Stability.StickFixedNPSM(:,i)]));
    yMin = 0;
    yMax = WingArea;

    % Start new window
    fig1 = obj.Controller.getFigure(91);

    % Plot the cg limitations for the corresponding optimum wing location
%     plot(Stability.StickFixedNP(:,i),Yvalues,LineColor,'LineWidth',LineWidth)
%     hold on
    plot(Stability.StickFixedNPSM(:,i),Yvalues,LineColor,'LineWidth',LineWidth)
    hold on
    plot(Control.Stall(:,i),Yvalues,LineColor,'LineWidth',LineWidth)
    hold on
    plot([xMin Stability.StickFixedNPSM(j,i)],[Planform.Tail.Area Planform.Tail.Area],LineColor,'LineWidth',LineWidth);
    
    % Plot text
%     text(Stability.StickFixedNP(NumberPosition,i),Yvalues(NumberPosition),'1','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
    text(Stability.StickFixedNPSM(NumberPosition,i),Yvalues(NumberPosition),'2','FontSize',TextFontSize,'FontWeight',LabelFontWeight)
    text(Control.Stall(NumberPosition,i),Yvalues(NumberPosition),'3','FontSize',TextFontSize,'FontWeight',LabelFontWeight)

    hleg = legend('1 Stick-Fixed NP','2 Control Stall');    
    grid on
    axis([xMin xMax yMin yMax])
    xlabel('x_{cg} w.r.t. LEMAC / MAC[-]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)
    ylabel('Horizontal Stabilizer Surface Area [m^2]','FontSize',LabelFontSize,'FontWeight',LabelFontWeight)    
    set(fig1,'visible','on')
    set(hleg,'Location','NorthEastOutside','FontSize',14)
    
    % Check if plot directory for StabilizingSurfaceSizing already exists
    slash = filesep;
    dirName = ['.plots' slash 'StabilizingSurfaceSizing'];
    if ~exist(dirName,'dir');
        mkdir(dirName);
    end

    % Move to .plots directory
    cd(Dir.PlotsDir)

    % Save the loading diagram plots
    saveas(fig1,fileName)

    % Move back to home directory
    cd(Dir.HomeDir)       
    
end

end
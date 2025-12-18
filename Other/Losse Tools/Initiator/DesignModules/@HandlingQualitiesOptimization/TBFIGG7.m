function [DCCF] = TBFIGG7(obj,DELTAF,FLAPTYPE)
%--------------------------------------------------------------------------
% This MATLAB script determines the variable DCCF, which is a graphically 
% required variable in the calculation of the contribution due to flap
% extension in the pitching moment. It is a digitized representation of
% Figure G-7 as present in Torenbeek.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% Determine the value for deltac/cf for a flapped wing. Torenbeek FIG G-7. 
% The following terminology is used:
%
% deltaf = flap deflection
% c      = wing chord
% cbar   = wing chord with flap extended
% cf     = flap chord
% deltac = cbar - c

%% Four different flap types are considered

% 1. - Fixed hinge
%    CURVE1 - A) zh/cf = 0.2
%    CURVE2 - B) zh/cf = 0.4
% 2. - Typical optimum flap position
%    CURVE3 - A) single slotted
%    CURVE4 - B) double slotted, fixed vane
% 3. CUVRE5 - Double slotted, variable geometry, with flap extension
% 4. - Fowler
%    CURVE7 - A) single slotted and double slotted with fixed vane
%    CURVE8 - B) double and triple slotted with flap extension

% Flap abbreviations and terminology: 
% FHA = Fixed Hinge Type A
% FHB = Fixed Hinge Type B
% TOFPA = Typical Optimum Flap Position A
% TOFPB = Typical Optimum Flap Position B
% DSFE = Double Slotted with Flap Extension
% FFX = Fowler Fixed Vane
% FFE = Fowler Flap Extension


%% Digitalize the curves

% y-coodinates
CURVE1 = [0 0.03 0.07 0.12 0.16 0.00 0.00];
CURVE2 = [0 0.08 0.15 0.23 0.31 0.39 0.48];
CURVE3 = [0 0.11 0.19 0.27 0.31 0.35 0.00];
CURVE4 = [0 0.14 0.25 0.34 0.41 0.44 0.44];
CURVE5 = [0 0.21 0.36 0.46 0.55 0.64 0.75];
CURVE6 = [0 0.47 0.52 0.58 0.63 0.00 0.00];
CURVE7 = [0 0.50 0.59 0.68 0.78 0.87 0.98];

% x-coordinates
x = [0 10 20 30 40 50 60];

%% Eliminate the zero y values and contribute the corresponding x values to
% the y curves

% y-coordinates
yCURVE1 = CURVE1(1:5);
yCURVE2 = CURVE2(1:7);
yCURVE3 = CURVE3(1:6);
yCURVE4 = CURVE4(1:7);
yCURVE5 = CURVE5(1:7);
yCURVE6 = CURVE6(1:5);
yCURVE7 = CURVE7(1:7);

xCURVE1 = x(1:5);
xCURVE2 = x(1:7);
xCURVE3 = x(1:6);
xCURVE4 = x(1:7);
xCURVE5 = x(1:7);
xCURVE6 = x(1:5);
xCURVE7 = x(1:7);

%% Correspond the curve to the given input flap type

if strcmp(FLAPTYPE,'FHA') == 1
    yCURVE = yCURVE1;
elseif strcmp(FLAPTYPE,'FHB') == 1
    yCURVE = yCURVE2;
elseif strcmp(FLAPTYPE,'TOFPA') == 1
    yCURVE = yCURVE3;
elseif strcmp(FLAPTYPE,'TOFPB') == 1
    yCURVE = yCURVE4;
elseif strcmp(FLAPTYPE,'DS') == 1
    yCURVE = yCURVE5;
elseif strcmp(FLAPTYPE,'SSF') == 1 || strcmp(FLAPTYPE,'DSFF')
    yCURVE = yCURVE6;
elseif strcmp(FLAPTYPE,'DSFE') == 1 || strcmp(FLAPTYPE,'TSF')
    yCURVE = yCURVE7;
end

%% Determine the deltac / cf ratio

% Determine between which x-coordinates the input flap deflection lies.
% Also determine the percentage offset between the lower value of these two
% points

if DELTAF <10
    yMin = yCURVE(1);
    yMax = yCURVE(2);
    PercentageDELTAF = DELTAF;
elseif DELTAF >= 10 && DELTAF < 20
    yMin = yCURVE(2);
    yMax = yCURVE(3);    
    PercentageDELTAF = (DELTAF-10);    
elseif DELTAF >= 20 && DELTAF < 30
    yMin = yCURVE(3);
    yMax = yCURVE(4);    
    PercentageDELTAF = (DELTAF-20);    
elseif DELTAF >= 30 && DELTAF < 40
    yMin = yCURVE(4);
    yMax = yCURVE(5);    
    PercentageDELTAF = (DELTAF-30);   
elseif DELTAF >= 40 && DELTAF < 50
    yMin = yCURVE(5);
    yMax = yCURVE(6);    
    PercentageDELTAF = (DELTAF-40);    
elseif DELTAF >= 50 && DELTAF < 60
    yMin = yCURVE(6);
    yMax = yCURVE(7);    
    PercentageDELTAF = (DELTAF-50);    
end   

%% Determine the value for deltac / cf

DCCF = yMin + (yMax+yMin)*PercentageDELTAF/100;

%% Plot the graph
% 
% % Filename
% fileName = sprintf('TBFIGG7 DELTAF = %2.1f FLAPTYPE = %s.jpg',DELTAF,FLAPTYPE);
% 
% % Define plot parameters
% LabelTextSize = 10;
% LabelTextFont = 'bold';
% LineColor = 'k';
% LineWidth = 1.5;
% PointStyle = 'r+';
% PointSize = 2;
% TextSize = 10;
% TextFont = 'bold';
% 
% fig1 = figure();
% 
% hold on
% 
% plot(xCURVE1,yCURVE1,LineColor,'LineWidth',LineWidth)
% plot(xCURVE2,yCURVE2,LineColor,'LineWidth',LineWidth)
% plot(xCURVE3,yCURVE3,'k--','LineWidth',LineWidth)
% plot(xCURVE4,yCURVE4,'k--','LineWidth',LineWidth)
% plot(xCURVE5,yCURVE5,LineColor,'LineWidth',LineWidth)
% plot(xCURVE6,yCURVE6,LineColor,'LineWidth',LineWidth)
% plot(xCURVE7,yCURVE7,LineColor,'LineWidth',LineWidth)
% plot(DELTAF,DCCF,PointStyle,'LineWidth',PointSize)
% 
% text(41,0.15,'Ia','FontSize',TextSize,'FontWeight',TextFont)
% text(58,0.50,'Ib','FontSize',TextSize,'FontWeight',TextFont)
% text(50,0.33,'IIa','FontSize',TextSize,'FontWeight',TextFont)
% text(50,0.46,'IIb','FontSize',TextSize,'FontWeight',TextFont)
% text(50,0.67,'III','FontSize',TextSize,'FontWeight',TextFont)
% text(41,0.63,'IVa','FontSize',TextSize,'FontWeight',TextFont)
% text(50,0.92,'IVb','FontSize',TextSize,'FontWeight',TextFont)
% 
% hold off
% grid on
% xlabel('\delta_f','FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% ylabel('\Delta c / c_f','rot',0,'Position',[-6 0.5],'FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% set(fig1,'visible','off')
% axis([0 60 0 1])
% title('TB FIG G-7')

% Save the loading diagram plots
% saveas(fig1,fullfile(obj.AircraftData.dirName, fileName))

end
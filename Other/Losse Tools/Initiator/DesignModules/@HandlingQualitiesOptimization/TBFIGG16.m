function [MU2] = TBFIGG16(obj,BFB,TAPER)
%--------------------------------------------------------------------------
% This MATLAB script determines the variable MU2, which is a graphically 
% required variable in the calculation of the contribution due to flap
% extension in the pitching moment. It is a digitized representation of
% Figure G-16 as present in Torenbeek.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% The variable MU2 depends on the taper ratio and the flap to span ratio

% y-coordinates taper curves
yTAPER00 = [0 0.36 0.65 0.90 1.05 1.16 1.24 1.30 1.33 1.34 1.34];
yTAPER02 = [0 0.26 0.47 0.65 0.79 0.91 0.99 1.05 1.11 1.14 1.16];
yTAPER04 = [0 0.19 0.35 0.50 0.62 0.75 0.82 0.89 0.95 1.02 1.05];
yTAPER06 = [0 0.14 0.27 0.41 0.52 0.63 0.72 0.81 0.90 0.96 1.02];
yTAPER08 = [0 0.12 0.23 0.34 0.45 0.55 0.65 0.75 0.84 0.92 1.00];
yTAPER10 = [0 0.10 0.20 0.30 0.40 0.50 0.60 0.70 0.80 0.90 1.00];

% x-coordinates taper curves
xTAPER00 = 0:1:10;
xTAPER02 = 1:1:11;
xTAPER04 = 2:1:12;
xTAPER06 = 3:1:13;
xTAPER08 = 4:1:14;
xTAPER10 = 5:1:15;

% y-coordinates span ratio curves
yBFB00 = [yTAPER00(1) yTAPER02(1) yTAPER04(1) yTAPER06(1) yTAPER08(1) yTAPER10(1)];
yBFB01 = [yTAPER00(2) yTAPER02(2) yTAPER04(2) yTAPER06(2) yTAPER08(2) yTAPER10(2)];
yBFB02 = [yTAPER00(3) yTAPER02(3) yTAPER04(3) yTAPER06(3) yTAPER08(3) yTAPER10(3)];
yBFB03 = [yTAPER00(4) yTAPER02(4) yTAPER04(4) yTAPER06(4) yTAPER08(4) yTAPER10(4)];
yBFB04 = [yTAPER00(5) yTAPER02(5) yTAPER04(5) yTAPER06(5) yTAPER08(5) yTAPER10(5)];
yBFB05 = [yTAPER00(6) yTAPER02(6) yTAPER04(6) yTAPER06(6) yTAPER08(6) yTAPER10(6)];
yBFB06 = [yTAPER00(7) yTAPER02(7) yTAPER04(7) yTAPER06(7) yTAPER08(7) yTAPER10(7)];
yBFB07 = [yTAPER00(8) yTAPER02(8) yTAPER04(8) yTAPER06(8) yTAPER08(8) yTAPER10(8)];
yBFB08 = [yTAPER00(9) yTAPER02(9) yTAPER04(9) yTAPER06(9) yTAPER08(9) yTAPER10(9)];
yBFB09 = [yTAPER00(10) yTAPER02(10) yTAPER04(10) yTAPER06(11) yTAPER08(10) yTAPER10(10)];
yBFB10 = [yTAPER00(11) yTAPER02(11) yTAPER04(11) yTAPER06(11) yTAPER08(11) yTAPER10(11)];

% x-coordiantes span ratio curves
xBFB00 = 0:1:5;
xBFB01 = 1:1:6;
xBFB02 = 2:1:7;
xBFB03 = 3:1:8;
xBFB04 = 4:1:9;
xBFB05 = 5:1:10;
xBFB06 = 6:1:11;
xBFB07 = 7:1:12;
xBFB08 = 8:1:13;
xBFB09 = 9:1:14;
xBFB10 = 10:1:15;

%% Determine the x and y values points 1,2,3,4 defined below

%    2----------3
%     -          -
%      -          -
%       -          -
%        1----------4

% First determine the range of x and y values corresponding to the taper
% input
if TAPER > 0 && TAPER < 0.2
    yMin = yTAPER00;
    yMax = yTAPER02;
    xMin = xTAPER00;
    xMax = xTAPER02;
    PercentageTaper = TAPER/2*1000;
elseif TAPER >= 0.2 && TAPER < 0.4
    yMin = yTAPER02;
    yMax = yTAPER04;
    xMin = xTAPER02;
    xMax = xTAPER04;
    PercentageTaper = (TAPER-0.2)/2*1000;
elseif TAPER >= 0.4 && TAPER < 0.6
    yMin = yTAPER04;
    yMax = yTAPER06;
    xMin = xTAPER04;
    xMax = xTAPER06;
    PercentageTaper = (TAPER-0.4)/2*1000;       
elseif TAPER >= 0.6 && TAPER < 0.8
    yMin = yTAPER06;
    yMax = yTAPER08;
    xMin = xTAPER06;
    xMax = xTAPER08;
    PercentageTaper = (TAPER-0.2)/2*1000;       
elseif TAPER >= 0.8 && TAPER < 1.0
    yMin = yTAPER08;
    yMax = yTAPER10;
    xMin = xTAPER08;
    xMax = xTAPER10;
    PercentageTaper = (TAPER-0.2)/2*1000;   
end

% Determine the x and y values for points 1,2,3,4 corresponding to the
% taper input and the sweep input
if BFB < 0.1
    xPOINT1 = xMin(1);
    yPOINT1 = yMin(1);
    xPOINT2 = xMax(1);
    yPOINT2 = yMax(1);
    xPOINT3 = xMax(2);
    yPOINT3 = yMax(2);
    xPOINT4 = xMin(2);
    yPOINT4 = yMin(2);
    PercentageBFB = BFB*1000;
elseif BFB >= 0.1 && BFB < 0.2
    xPOINT1 = xMin(2);
    yPOINT1 = yMin(2);
    xPOINT2 = xMax(2);
    yPOINT2 = yMax(2);
    xPOINT3 = xMax(3);
    yPOINT3 = yMax(3);
    xPOINT4 = xMin(3);
    yPOINT4 = yMin(3);  
    PercentageBFB = (BFB-0.1)*1000;    
elseif BFB >= 0.2 && BFB < 0.3
    xPOINT1 = xMin(3);
    yPOINT1 = yMin(3);
    xPOINT2 = xMax(3);
    yPOINT2 = yMax(3);
    xPOINT3 = xMax(4);
    yPOINT3 = yMax(4);
    xPOINT4 = xMin(4);
    yPOINT4 = yMin(4);  
    PercentageBFB = (BFB-0.2)*1000;    
elseif BFB >= 0.3 && BFB < 0.4
    xPOINT1 = xMin(4);
    yPOINT1 = yMin(4);
    xPOINT2 = xMax(4);
    yPOINT2 = yMax(4);
    xPOINT3 = xMax(5);
    yPOINT3 = yMax(5);
    xPOINT4 = xMin(5);
    yPOINT4 = yMin(5);   
    PercentageBFB = (BFB-0.3)*1000;    
elseif BFB >= 0.4 && BFB < 0.5
    xPOINT1 = xMin(5);
    yPOINT1 = yMin(5);
    xPOINT2 = xMax(5);
    yPOINT2 = yMax(5);
    xPOINT3 = xMax(6);
    yPOINT3 = yMax(6);
    xPOINT4 = xMin(6);
    yPOINT4 = yMin(6);   
    PercentageBFB = (BFB-0.4)*1000;    
elseif BFB >= 0.5 && BFB < 0.6
    xPOINT1 = xMin(6);
    yPOINT1 = yMin(6);
    xPOINT2 = xMax(6);
    yPOINT2 = yMax(6);
    xPOINT3 = xMax(7);
    yPOINT3 = yMax(7);
    xPOINT4 = xMin(7);
    yPOINT4 = yMin(7);
    PercentageBFB = (BFB-0.5)*1000;    
elseif BFB >= 0.6 && BFB < 0.7
    xPOINT1 = xMin(7);
    yPOINT1 = yMin(7);
    xPOINT2 = xMax(7);
    yPOINT2 = yMax(7);
    xPOINT3 = xMax(8);
    yPOINT3 = yMax(8);
    xPOINT4 = xMin(8);
    yPOINT4 = yMin(8);   
    PercentageBFB = (BFB-0.6)*1000;    
elseif BFB >= 0.7 && BFB < 0.8
    xPOINT1 = xMin(8);
    yPOINT1 = yMin(8);
    xPOINT2 = xMax(8);
    yPOINT2 = yMax(8);
    xPOINT3 = xMax(9);
    yPOINT3 = yMax(9);
    xPOINT4 = xMin(9);
    yPOINT4 = yMin(9);  
    PercentageBFB = (BFB-0.7)*1000;    
elseif BFB >= 0.8 && BFB < 0.9
    xPOINT1 = xMin(9);
    yPOINT1 = yMin(9);
    xPOINT2 = xMax(9);
    yPOINT2 = yMax(9);
    xPOINT3 = xMax(10);
    yPOINT3 = yMax(10);
    xPOINT4 = xMin(10);
    yPOINT4 = yMin(10); 
    PercentageBFB = (BFB-0.8)*1000;    
elseif BFB >= 0.9
    xPOINT1 = xMin(10);
    yPOINT1 = yMin(10);
    xPOINT2 = xMax(10);
    yPOINT2 = yMax(10);
    xPOINT3 = xMax(11);
    yPOINT3 = yMax(11);
    xPOINT4 = xMin(11);
    yPOINT4 = yMin(11);   
    PercentageBFB = (BFB-0.9)*1000;    
end
    
%% Determine the value for MU2

% Determine the upper and lower values between the span ratio
yUpper = yPOINT2 + (yPOINT3-yPOINT2)*PercentageBFB/100;
yLower = yPOINT1 + (yPOINT4-yPOINT1)*PercentageBFB/100;
xUpper = xPOINT2 + (xPOINT3-xPOINT2)*PercentageBFB/100;
xLower = xPOINT1 + (xPOINT4-xPOINT1)*PercentageBFB/100;

% Determine the values for MU2 and its x location
MU2 = yLower + (yUpper-yLower)*PercentageTaper/100;
xMU2 = xLower + (xUpper-xLower)*PercentageTaper/100;

%% Plot
% 
% % Filename
% fileName = sprintf('TBFIGG16 BFB = %0.2f TAPER = %0.2f.jpg',BFB,TAPER);
% 
% % Define plot parameters
% LabelTextSize = 10;
% LabelTextFont = 'bold';
% LineColor = 'k';
% LineWidth = 1.5;
% PointStyle = 'r+';
% PointSize = 2;
% TextSize = 9;
% TextFont = 'bold';
% 
% texttaper00 = '\lambda = 0';
% texttaper02 = '\lambda = 0.2';
% texttaper04 = '\lambda = 0.4';
% texttaper06 = '\lambda = 0.6';
% texttaper08 = '\lambda = 0.8';
% texttaper10 = '\lambda = 1';
% textratio00 = 'BFB = 0';
% textratio01 = 'BFB = 0.1';
% textratio02 = 'BFB = 0.2';
% textratio03 = 'BFB = 0.3';
% textratio04 = 'BFB = 0.4';
% textratio05 = 'BFB = 0.5';
% textratio06 = 'BFB = 0.6';
% textratio07 = 'BFB = 0.7';
% textratio08 = 'BFB = 0.8';
% textratio09 = 'BFB = 0.9';
% textratio10 = 'BFB = 1.0';
% 
% fig1 = figure();
% 
% hold on
% 
% plot(xTAPER00,yTAPER00,LineColor,'LineWidth',LineWidth)
% plot(xTAPER02,yTAPER02,LineColor,'LineWidth',LineWidth)
% plot(xTAPER04,yTAPER04,LineColor,'LineWidth',LineWidth)
% plot(xTAPER06,yTAPER06,LineColor,'LineWidth',LineWidth)
% plot(xTAPER08,yTAPER08,LineColor,'LineWidth',LineWidth)
% plot(xTAPER10,yTAPER10,LineColor,'LineWidth',LineWidth)
% plot(xBFB00,yBFB00,LineColor,'LineWidth',LineWidth)
% plot(xBFB01,yBFB01,LineColor,'LineWidth',LineWidth)
% plot(xBFB02,yBFB02,LineColor,'LineWidth',LineWidth)
% plot(xBFB03,yBFB03,LineColor,'LineWidth',LineWidth)
% plot(xBFB04,yBFB04,LineColor,'LineWidth',LineWidth)
% plot(xBFB05,yBFB05,LineColor,'LineWidth',LineWidth)
% plot(xBFB06,yBFB06,LineColor,'LineWidth',LineWidth)
% plot(xBFB07,yBFB07,LineColor,'LineWidth',LineWidth)
% plot(xBFB08,yBFB08,LineColor,'LineWidth',LineWidth)
% plot(xBFB09,yBFB09,LineColor,'LineWidth',LineWidth)
% plot(xBFB10,yBFB10,LineColor,'LineWidth',LineWidth)
% plot(xMU2,MU2,PointStyle,'LineWidth',PointSize)
% 
% text(xTAPER00(11),yTAPER00(11),texttaper00,'FontSize',TextSize,'FontWeight',TextFont);
% text(xTAPER02(11),yTAPER02(11),texttaper02,'FontSize',TextSize,'FontWeight',TextFont);
% text(xTAPER04(11),yTAPER04(11),texttaper04,'FontSize',TextSize,'FontWeight',TextFont);
% text(xTAPER06(11),yTAPER06(11),texttaper06,'FontSize',TextSize,'FontWeight',TextFont);
% text(xTAPER08(11),yTAPER08(11),texttaper08,'FontSize',TextSize,'FontWeight',TextFont);
% text(xTAPER10(11),yTAPER10(11),texttaper10,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB00(1),yBFB00(1),textratio00,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB01(1),yBFB01(1),textratio01,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB02(1),yBFB02(1),textratio02,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB03(1),yBFB03(1),textratio03,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB04(1),yBFB04(1),textratio04,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB05(1),yBFB05(1),textratio05,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB06(1),yBFB06(1),textratio06,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB07(1),yBFB07(1),textratio07,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB08(1),yBFB08(1),textratio08,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB09(1),yBFB09(1),textratio09,'FontSize',TextSize,'FontWeight',TextFont);
% text(xBFB10(1),yBFB10(1),textratio10,'FontSize',TextSize,'FontWeight',TextFont);
% 
% hold off
% grid on
% xlabel('[-]','FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% ylabel('\mu_2','rot',0,'Position',[-1.5 0.65],'FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% set(fig1,'visible','off')
% axis([0 16 0 1.4])
% title('TB FIG G-16')

% Save the loading diagram plots
% saveas(fig1,fullfile(obj.AircraftData.dirName, fileName))

end

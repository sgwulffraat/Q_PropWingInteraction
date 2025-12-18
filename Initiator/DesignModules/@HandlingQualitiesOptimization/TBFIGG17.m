function [MU3] = TBFIGG17(obj,BFB,TAPER)
%--------------------------------------------------------------------------
% This MATLAB script determines the variable MU3, which is a graphically 
% required variable in the calculation of the contribution due to flap
% extension in the pitching moment. It is a digitized representation of
% Figure G-17 as present in Torenbeek.
% 
% Written by: Quinten Jansen (2014)
%--------------------------------------------------------------------------
%% The variable MU3 depends on the taper ratio and the flap span ratio

x = 0:0.1:1;

% y-coordinates taper curves
TAPER00 = [0 0.022 0.039 0.049 0.048 0.045 0.033 0.023 0.010 0.004 0];
TAPER02 = [0 0.023 0.042 0.054 0.057 0.054 0.046 0.036 0.024 0.013 0];
TAPER04 = [0 0.026 0.043 0.055 0.059 0.058 0.053 0.044 0.031 0.017 0];
TAPER06 = [0 0.030 0.045 0.055 0.063 0.062 0.057 0.047 0.035 0.018 0];
TAPER08 = [0 0.031 0.046 0.056 0.064 0.064 0.058 0.052 0.038 0.023 0];
TAPER10 = [0 0.032 0.047 0.057 0.065 0.065 0.060 0.053 0.041 0.024 0];

Polynomial = 3;

% Poly 
PolyTAPER00 = polyfit(x,TAPER00,Polynomial);
PolyTAPER02 = polyfit(x,TAPER02,Polynomial);
PolyTAPER04 = polyfit(x,TAPER04,Polynomial);
PolyTAPER06 = polyfit(x,TAPER06,Polynomial);
PolyTAPER08 = polyfit(x,TAPER08,Polynomial);
PolyTAPER10 = polyfit(x,TAPER10,Polynomial);

% Obtain the New BFB Y-Values
TAPER00 = polyval(PolyTAPER00,x);
TAPER02 = polyval(PolyTAPER02,x);
TAPER04 = polyval(PolyTAPER04,x);
TAPER06 = polyval(PolyTAPER06,x);
TAPER08 = polyval(PolyTAPER08,x);
TAPER10 = polyval(PolyTAPER10,x);

%% Determine the upper and lower BFB limits

if BFB < 0.1
    BFBMin = x(1)*10+1;
    BFBMax = x(2)*10+1;
    PercentageBFB = BFB*100;
elseif BFB >= 0.1 && BFB < 0.2
    BFBMin = x(2)*10+1;
    BFBMax = x(3)*10+1;
    PercentageBFB = (BFB-0.1)*100;    
elseif BFB >= 0.2 && BFB < 0.3
    BFBMin = x(3)*10+1;
    BFBMax = x(4)*10+1;
    PercentageBFB = (BFB-0.2)*100;
elseif BFB >= 0.3 && BFB < 0.4
    BFBMin = x(4)*10+1;
    BFBMax = x(5)*10+1;
    PercentageBFB = (BFB-0.3)*100;
elseif BFB >= 0.4 && BFB < 0.5
    BFBMin = x(5)*10+1;
    BFBMax = x(6)*10+1;
    PercentageBFB = (BFB-0.4)*1000;
elseif BFB >= 0.5 && BFB < 0.6
    BFBMin = x(6)*10+1;
    BFBMax = x(7)*10+1;
    PercentageBFB = (BFB-0.5)*1000;
elseif BFB >= 0.6 && BFB < 0.7
    BFBMin = x(7)*10+1;
    BFBMax = x(8)*10+1;
    PercentageBFB = (BFB-0.6)*1000;
elseif BFB >= 0.7 && BFB < 0.8
    BFBMin = x(8)*10+1;
    BFBMax = x(9)*10+1;
    PercentageBFB = (BFB-0.7)*1000;
elseif BFB >= 0.8 && BFB < 0.9
    BFBMin = x(9)*10+1;
    BFBMax = x(10)*10+1;
    PercentageBFB = (BFB-0.8)*1000;
elseif BFB >= 0.9
    BFBMin = x(10)*10+1;
    BFBMax = x(11)*10+1;
    PercentageBFB = (BFB-0.9)*1000;
end

%% Determine the upper and lower taper limits

if TAPER < 0.2
    yPOINT1 = TAPER00(BFBMin);
    yPOINT2 = TAPER02(BFBMin);
    yPOINT3 = TAPER02(BFBMax);
    yPOINT4 = TAPER00(BFBMax);
    PercentageTaper = TAPER/2*1000;
elseif TAPER >= 0.2 && TAPER < 0.4
    yPOINT1 = TAPER02(BFBMin);
    yPOINT2 = TAPER04(BFBMin);
    yPOINT3 = TAPER04(BFBMax);
    yPOINT4 = TAPER02(BFBMax);
    PercentageTaper = (TAPER-0.2)/2*1000;    
elseif TAPER >= 0.4 && TAPER < 0.6
    yPOINT1 = TAPER04(BFBMin);
    yPOINT2 = TAPER06(BFBMin);
    yPOINT3 = TAPER06(BFBMax);
    yPOINT4 = TAPER04(BFBMax);
    PercentageTaper = (TAPER-0.4)/2*1000;      
elseif TAPER >= 0.6 && TAPER < 0.8
    yPOINT1 = TAPER06(BFBMin);
    yPOINT2 = TAPER08(BFBMin);
    yPOINT3 = TAPER08(BFBMax);
    yPOINT4 = TAPER06(BFBMax);
    PercentageTaper = (TAPER-0.6)/2*1000;     
elseif TAPER >= 0.8
    yPOINT1 = TAPER08(BFBMin);
    yPOINT2 = TAPER10(BFBMin);
    yPOINT3 = TAPER10(BFBMax);
    yPOINT4 = TAPER08(BFBMax);
    PercentageTaper = (TAPER-0.8)/2*1000;
end   

%% Determine the value for MU3

yLEFT = yPOINT1 + (yPOINT2 - yPOINT1)*PercentageTaper/100;
yRIGHT = yPOINT4 + (yPOINT3 - yPOINT4)*PercentageTaper/100;

xMU3 = ((BFBMin-1) + ((BFBMax-1)-(BFBMin-1))*PercentageBFB/100)/10;
MU3 = yLEFT + (yRIGHT - yLEFT)*PercentageTaper/100;

%% Plot
% 
% % Filename
% fileName = sprintf('TBFIGG17 BFB = %0.2f TAPER = %0.2f.jpg',BFB,TAPER);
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
% TextTaper00 = '\lambda = 0';
% TextTaper02 = '\lambda = 0.2';
% TextTaper04 = '\lambda = 0.4';
% TextTaper06 = '\lambda = 0.6';
% TextTaper08 = '\lambda = 0.8';
% TextTaper10 = '\lambda = 1.0';
% 
% fig1 = figure();
% 
% hold on
% 
% plot(x,TAPER00,LineColor,'LineWidth',LineWidth)
% plot(x,TAPER02,LineColor,'LineWidth',LineWidth)
% plot(x,TAPER04,LineColor,'LineWidth',LineWidth)
% plot(x,TAPER06,LineColor,'LineWidth',LineWidth)
% plot(x,TAPER08,LineColor,'LineWidth',LineWidth)
% plot(x,TAPER10,LineColor,'LineWidth',LineWidth)
% plot(xMU3,MU3,PointStyle,'LineWidth',PointSize)
% 
% text(0.6,0.035,TextTaper00,'FontSize',TextSize,'FontWeight',TextFont)
% text(0.6,0.045,TextTaper02,'FontSize',TextSize,'FontWeight',TextFont)
% text(0.6,0.052,TextTaper04,'FontSize',TextSize,'FontWeight',TextFont)
% text(0.6,0.056,TextTaper06,'FontSize',TextSize,'FontWeight',TextFont)
% text(0.6,0.060,TextTaper08,'FontSize',TextSize,'FontWeight',TextFont)
% text(0.6,0.062,TextTaper10,'FontSize',TextSize,'FontWeight',TextFont)
% 
% hold off
% grid on
% xlabel('b_f / b','FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% ylabel('\mu_3','rot',0,'Position',[-0.1 0.04],'FontSize',LabelTextSize,'FontWeight',LabelTextFont)
% set(fig1,'visible','off')
% axis([0 1 0 0.07])
% title('TB FIG G-17')

% Save the loading diagram plots
% saveas(fig1,fullfile(obj.AircraftData.dirName, fileName))

end
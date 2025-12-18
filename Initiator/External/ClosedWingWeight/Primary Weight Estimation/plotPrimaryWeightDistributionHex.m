function [] = plotPrimaryWeightDistributionHex(Model,BeamWeights,PlotProperties)

%% Wing Plot
BeamLEPos = zeros(2*length(Model.l),3);
BeamTEPos = zeros(2*length(Model.l),3);
for i = 1:length(Model.l)
    BeamLEPos((i-1)*2+1:(i-1)*2+2,:) = getBeamNodeLEPos(Model,i);
    BeamTEPos((i-1)*2+1:(i-1)*2+2,:) = getBeamNodeTEPos(Model,i);
end

x = [];
y = [];
z = [];
for i = 1:length(Model.l)
    x = cat(1,x,[BeamLEPos((i-1)*2+1,1), BeamLEPos((i-1)*2+2,1), BeamTEPos((i-1)*2+2,1), BeamTEPos((i-1)*2+1,1)]);
    y = cat(1,y,[BeamLEPos((i-1)*2+1,2), BeamLEPos((i-1)*2+2,2), BeamTEPos((i-1)*2+2,2), BeamTEPos((i-1)*2+1,2)]);
    z = cat(1,z,[BeamLEPos((i-1)*2+1,3), BeamLEPos((i-1)*2+2,3), BeamTEPos((i-1)*2+2,3), BeamTEPos((i-1)*2+1,3)]);
end

BeamWeights_m = BeamWeights./Model.l;
BeamWeights_mMin = floor(min(BeamWeights_m)/50)*50;
BeamWeights_mMax = ceil(max(BeamWeights_m)/50)*50;

figure()
ColorIndex = [];
BTR = [];
cm = colormap('jet');
for i = 1:length(Model.l)
    ColorIndex = cat(1,ColorIndex,(BeamWeights_m(i)-BeamWeights_mMin)/(BeamWeights_mMax-BeamWeights_mMin));
    colorID = max(1, sum(ColorIndex(i) > [0:1/length(cm(:,1)):1])); 
    BTR = cat(1,BTR,cm(colorID, :));
end

Ticks = linspace(round(BeamWeights_mMin),round(BeamWeights_mMax),11);

hold on
for i = 1:length(Model.l)
    patch(x(i,:),y(i,:),z(i,:),BTR(i,:),'LineStyle','none')
end
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
zlabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
c = colorbar('TickLabels',Ticks);
c.Label.String = 'Beam Weight (kg/m)';
axis equal

%% Full Wing Plot

x = [x;x];
y = [y;-1*y];
z = [z;z];
BTR = [BTR;BTR];

figure()
colormap('jet');

hold on
for i = 1:2*length(Model.l)
    patch(x(i,:),y(i,:),z(i,:),BTR(i,:),'LineStyle','none')
end
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
zlabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
c = colorbar('TickLabels',Ticks);
c.Label.String = 'Beam Weight (kg/m)';
axis equal

%% OLD
% BeamPositions = zeros(2*length(Model.l),3);
% for i = 1:length(Model.l)
%     BeamPositions((i-1)*2+1:(i-1)*2+2,:) = getBeamNodePos(Model,i);
% end
% 
% BeamWeights_m = BeamWeights./Model.l;
% BeamWeights_mMin = floor(min(BeamWeights_m)/50)*50;
% BeamWeights_mMax = ceil(max(BeamWeights_m)/50)*50;
% % BeamWeights_mMin = max([0,floor(log(min(BeamWeights_m))/log(100))])*100;
% % BeamWeights_mMax = ceil(log(max(BeamWeights_m))/log(100))*100;
% 
% %% 
% figure()
% ColorIndex = [];
% RGB = [];
% BTR = [];
% cm = colormap('jet');
% for i = 1:length(Model.l)
%     ColorIndex = cat(1,ColorIndex,(BeamWeights_m(i)-BeamWeights_mMin)/(BeamWeights_mMax-BeamWeights_mMin));
% %     RGB = cat(1,RGB,[2*ColorIndex(i), 2*(1-ColorIndex(i)), 0]); 
%     colorID = max(1, sum(ColorIndex(i) > [0:1/length(cm(:,1)):1])); 
%     BTR = cat(1,BTR,cm(colorID, :));
% end
% 
% % RGB(RGB>1) = 1;
% Ticks = linspace(round(BeamWeights_mMin),round(BeamWeights_mMax),11);
% 
% hold on
% for i = 1:length(Model.l)
%     plot3(BeamPositions((i-1)*2+1:(i-1)*2+2,1),BeamPositions((i-1)*2+1:(i-1)*2+2,2),BeamPositions((i-1)*2+1:(i-1)*2+2,3),'Color',BTR(i,:),'Marker','none','linewidth',4)
% end
% xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
% ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
% zlabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
% set(gca,'fontsize',PlotProperties.FSaxis)
% c = colorbar('TickLabels',Ticks);
% c.Label.String = 'Beam Weight (kg/m)';


% figure()
% plot(BeamPositions(:,1),BeamWeights,'x-','linewidth',PlotProperties.LineWidth)
% xlabel('x-coordinate beam element center [-]','fontsize',PlotProperties.FSlabel)
% ylabel('Beam element weight [kg]','fontsize',PlotProperties.FSlabel)
% set(gca,'fontsize',PlotProperties.FSaxis)
% grid on
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/WeightDistribution_X')
%     print('-dpng','Figures/WeightDistribution_X')
% end
% 
% figure()
% plot(BeamPositions(:,2),BeamWeights,'x-','linewidth',PlotProperties.LineWidth)
% xlabel('y-coordinate beam element center [-]','fontsize',PlotProperties.FSlabel)
% ylabel('Beam element weight [kg]','fontsize',PlotProperties.FSlabel)
% set(gca,'fontsize',PlotProperties.FSaxis)
% grid on
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/WeightDistribution_Y')
%     print('-dpng','Figures/WeightDistribution_Y')
% end
% 
% figure()
% plot(BeamPositions(:,3),BeamWeights,'x-','linewidth',PlotProperties.LineWidth)
% xlabel('z-coordinate beam element center [-]','fontsize',PlotProperties.FSlabel)
% ylabel('Beam element weight [kg]','fontsize',PlotProperties.FSlabel)
% set(gca,'fontsize',PlotProperties.FSaxis)
% grid on
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/WeightDistribution_Z')
%     print('-dpng','Figures/WeightDistribution_Z')
% end
% 
% figure()
% plot(1:length(BeamWeights),BeamWeights,'x-','linewidth',PlotProperties.LineWidth)
% xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
% ylabel('Beam element weight [kg]','fontsize',PlotProperties.FSlabel)
% set(gca,'fontsize',PlotProperties.FSaxis)
% grid on
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/WeightDistribution_id')
%     print('-dpng','Figures/WeightDistribution_id')
% end

end


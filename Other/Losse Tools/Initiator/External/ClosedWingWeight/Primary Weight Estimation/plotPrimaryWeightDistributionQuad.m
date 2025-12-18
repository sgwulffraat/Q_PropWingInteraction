function [] = plotPrimaryWeightDistributionQuad(Model,BeamWeights,PlotProperties)

%% Wing Plot

breaks = 1;
for i = 1:length(Model.Names)
    Beams = getSurfaceBeams(Model,Model.Names{i});
    breaks = cat(1,breaks,Beams(end));
end

minipage_width = 1;
fig_width = 0.475;
font_req_pt = 10;
font_size = font_req_pt / (minipage_width*fig_width);
fig_width = 10;
fig_height = fig_width/2;
id_fin = 185;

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
set(gca,'fontsize',font_size)
    set(gcf, 'PaperPositionMode', 'manual');
    set(gcf, 'PaperUnits', 'inches');
    set(gcf, 'PaperPosition', [0 0 fig_width fig_height]); % last 2 are width/height.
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
xlabel('X [m]','Interpreter','Latex')
ylabel('Y [m]','Interpreter','Latex')
zlabel('Z [m]','Interpreter','Latex')
c = colorbar('TickLabels',Ticks);
c.Label.String = 'Beam Weight (kg/m)';
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
axis equal
if PlotProperties.Saving == 1
    print('-depsc','Figures/SingleWing')
    print('-dpng','Figures/SingleWing')
end

%% Wingbox Plot

BeamNodePos = zeros(2*length(Model.l),3);
BeamNodeWidth = zeros(2*length(Model.l),1);
BeamNodeHeight = zeros(2*length(Model.l),1);
for i = 1:length(Model.l)
    BeamNodePos((i-1)*2+1:(i-1)*2+2,:) = getBeamNodePos(Model,i);
    BeamNodeWidth((i-1)*2+1:(i-1)*2+2,1) = getBeamNodeWidths(Model,i);
    BeamNodeHeight((i-1)*2+1:(i-1)*2+2,1) = getBeamNodeHeights(Model,i);
end

[lambda, ~] = directionCosines(Model);

FrontSparLow = [];
FrontSparUp = [];
RearSparLow = [];
RearSparUp = [];

for i = 1:length(Model.l)
    for k = 1:2
    FrontSparLow = cat(1,FrontSparLow,(BeamNodePos((i-1)*2+k,:)' + inv(lambda{i})*[ 0; BeamNodeWidth((i-1)*2+k,1)/2; -BeamNodeHeight((i-1)*2+k,1)/2])');
    FrontSparUp = cat(1,FrontSparUp,(BeamNodePos((i-1)*2+k,:)' + inv(lambda{i})*[ 0; BeamNodeWidth((i-1)*2+k,1)/2; BeamNodeHeight((i-1)*2+k,1)/2])');
    RearSparLow = cat(1,RearSparLow,(BeamNodePos((i-1)*2+k,:)' + inv(lambda{i})*[ 0; -BeamNodeWidth((i-1)*2+k,1)/2; -BeamNodeHeight((i-1)*2+k,1)/2])');
    RearSparUp = cat(1,RearSparUp,(BeamNodePos((i-1)*2+k,:)' + inv(lambda{i})*[ 0; -BeamNodeWidth((i-1)*2+k,1)/2; BeamNodeHeight((i-1)*2+k,1)/2])');
    end
end

xFrontSpar = [];
yFrontSpar = [];
zFrontSpar = [];
xRearSpar = [];
yRearSpar = [];
zRearSpar = [];
xTop = [];
yTop = [];
zTop = [];
xBot = [];
yBot = [];
zBot = [];

for i = 1:length(Model.l)
    xFrontSpar = cat(1,xFrontSpar,[FrontSparLow((i-1)*2+1,1), FrontSparLow((i-1)*2+2,1), FrontSparUp((i-1)*2+2,1), FrontSparUp((i-1)*2+1,1)]);
    yFrontSpar = cat(1,yFrontSpar,[FrontSparLow((i-1)*2+1,2), FrontSparLow((i-1)*2+2,2), FrontSparUp((i-1)*2+2,2), FrontSparUp((i-1)*2+1,2)]);
    zFrontSpar = cat(1,zFrontSpar,[FrontSparLow((i-1)*2+1,3), FrontSparLow((i-1)*2+2,3), FrontSparUp((i-1)*2+2,3), FrontSparUp((i-1)*2+1,3)]);
    xRearSpar = cat(1,xRearSpar,[RearSparLow((i-1)*2+1,1), RearSparLow((i-1)*2+2,1), RearSparUp((i-1)*2+2,1), RearSparUp((i-1)*2+1,1)]);
    yRearSpar = cat(1,yRearSpar,[RearSparLow((i-1)*2+1,2), RearSparLow((i-1)*2+2,2), RearSparUp((i-1)*2+2,2), RearSparUp((i-1)*2+1,2)]);
    zRearSpar = cat(1,zRearSpar,[RearSparLow((i-1)*2+1,3), RearSparLow((i-1)*2+2,3), RearSparUp((i-1)*2+2,3), RearSparUp((i-1)*2+1,3)]);
    xTop = cat(1,xTop,[FrontSparUp((i-1)*2+1,1), FrontSparUp((i-1)*2+2,1), RearSparUp((i-1)*2+2,1), RearSparUp((i-1)*2+1,1)]);
    yTop = cat(1,yTop,[FrontSparUp((i-1)*2+1,2), FrontSparUp((i-1)*2+2,2), RearSparUp((i-1)*2+2,2), RearSparUp((i-1)*2+1,2)]);
    zTop = cat(1,zTop,[FrontSparUp((i-1)*2+1,3), FrontSparUp((i-1)*2+2,3), RearSparUp((i-1)*2+2,3), RearSparUp((i-1)*2+1,3)]);
    xBot = cat(1,xBot,[FrontSparLow((i-1)*2+1,1), FrontSparLow((i-1)*2+2,1), RearSparLow((i-1)*2+2,1), RearSparLow((i-1)*2+1,1)]);
    yBot = cat(1,yBot,[FrontSparLow((i-1)*2+1,2), FrontSparLow((i-1)*2+2,2), RearSparLow((i-1)*2+2,2), RearSparLow((i-1)*2+1,2)]);
    zBot = cat(1,zBot,[FrontSparLow((i-1)*2+1,3), FrontSparLow((i-1)*2+2,3), RearSparLow((i-1)*2+2,3), RearSparLow((i-1)*2+1,3)]);
end

figure()
colormap('jet');
hold on
for i = 1:length(Model.l)
    patch(xFrontSpar(i,:),yFrontSpar(i,:),zFrontSpar(i,:),BTR(i,:),'LineStyle','none')
    patch(xRearSpar(i,:),yRearSpar(i,:),zRearSpar(i,:),BTR(i,:),'LineStyle','none')
    patch(xBot(i,:),yBot(i,:),zBot(i,:),BTR(i,:),'LineStyle','none')
    patch(xTop(i,:),yTop(i,:),zTop(i,:),BTR(i,:),'LineStyle','none')
end
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
zlabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
m = colorbar('TickLabels',Ticks);
m.Label.String = 'Beam Weight (kg/m)';
axis equal

%% Full Wing Plot

x = [x;x];
y = [y;-1*y];
z = [z;z];
BTR = [BTR;BTR];

figure()
set(gca,'fontsize',font_size)
    set(gcf, 'PaperPositionMode', 'manual');
    set(gcf, 'PaperUnits', 'inches');
    set(gcf, 'PaperPosition', [0 0 fig_width fig_height]); % last 2 are width/height.
colormap('jet');

hold on
for i = 1:2*length(Model.l)
    patch(x(i,:),y(i,:),z(i,:),BTR(i,:),'LineStyle','none')
end
view(3)
xlabel('X [m]','Interpreter','Latex')
ylabel('Y [m]','Interpreter','Latex')
zlabel('Z [m]','Interpreter','Latex')
c = colorbar('TickLabels',Ticks);
c.Label.String = 'Beam Weight (kg/m)';
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
axis equal
if PlotProperties.Saving == 1
    print('-depsc','Figures/Results_3d')
    print('-dpng','Figures/Results_3d')
end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.l),BeamWeights_m(:,1),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
xlabel('Beam element [-]','Interpreter','latex')
ylabel('$W_{beam}/m$ [kg/m]','Interpreter','Latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
plot([id_fin id_fin],ylim,'--r','linewidth',PlotProperties.LineWidth/2)
if PlotProperties.Saving == 1
    print('-depsc','Figures/BeamResults')
    print('-dpng','Figures/BeamResults')
end


%% Full WingBox Plot

xFrontSpar = [xFrontSpar;xFrontSpar];
yFrontSpar = [yFrontSpar;-1*yFrontSpar];
zFrontSpar = [zFrontSpar;zFrontSpar];
xRearSpar = [xRearSpar;xRearSpar];
yRearSpar = [yRearSpar;-1*yRearSpar];
zRearSpar = [zRearSpar;zRearSpar];
xTop = [xTop;xTop];
yTop = [yTop;-1*yTop];
zTop = [zTop;zTop];
xBot = [xBot;xBot];
yBot = [yBot;-1*yBot];
zBot = [zBot;zBot];

figure()
colormap('jet');
hold on
for i = 1:2*length(Model.l)
    patch(xFrontSpar(i,:),yFrontSpar(i,:),zFrontSpar(i,:),BTR(i,:),'LineStyle','none')
    patch(xRearSpar(i,:),yRearSpar(i,:),zRearSpar(i,:),BTR(i,:),'LineStyle','none')
    patch(xBot(i,:),yBot(i,:),zBot(i,:),BTR(i,:),'LineStyle','none')
    patch(xTop(i,:),yTop(i,:),zTop(i,:),BTR(i,:),'LineStyle','none')
end
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
zlabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
m = colorbar('TickLabels',Ticks);
m.Label.String = 'Beam Weight (kg/m)';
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


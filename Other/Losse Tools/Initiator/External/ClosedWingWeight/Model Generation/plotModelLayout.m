function [] = plotModelLayout(Model,PlotProperties)

minipage_width = 1;
fig_width = 0.7;
font_req_pt = 10;
font_size = font_req_pt / (minipage_width*fig_width);
fig_width = 10;
fig_height = fig_width/2;
fin_id = 185;

loc = getGlobalNodePos(Model,fin_id);

figure()
hold on
set(gca,'fontsize',font_size)
    set(gcf, 'PaperPositionMode', 'manual');
    set(gcf, 'PaperUnits', 'inches');
    set(gcf, 'PaperPosition', [0 0 fig_width fig_height]); % last 2 are width/height.
plot3(Model.NodePositions(:,1),Model.NodePositions(:,2),Model.NodePositions(:,3),'x-','linewidth',PlotProperties.LineWidth/2)
% plot3(loc(1),loc(2),loc(3),'rx','linewidth',PlotProperties.LineWidth)
view(3)
xlabel('X [m]','Interpreter','Latex')
ylabel('Y [m]','Interpreter','Latex')
zlabel('Z [m]','Interpreter','Latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
if PlotProperties.Saving == 1
    print('-depsc','Figures/ModelLayout_3d')
    print('-dpng','Figures/ModelLayout_3d')
end

figure()
plot(Model.NodePositions(:,1),Model.NodePositions(:,2),'x-','linewidth',PlotProperties.LineWidth)
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/ModelLayout_XY')
    print('-dpng','Figures/ModelLayout_XY')
end

figure()
plot(Model.NodePositions(:,1),Model.NodePositions(:,3),'x-','linewidth',PlotProperties.LineWidth)
xlabel('global x-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/ModelLayout_XZ')
    print('-dpng','Figures/ModelLayout_XZ')
end

figure()
plot(Model.NodePositions(:,2),Model.NodePositions(:,3),'x-','linewidth',PlotProperties.LineWidth)
xlabel('global y-coordinate [-]','fontsize',PlotProperties.FSlabel)
ylabel('global z-coordinate [-]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/ModelLayout_YZ')
    print('-dpng','Figures/ModelLayout_YZ')
end

end

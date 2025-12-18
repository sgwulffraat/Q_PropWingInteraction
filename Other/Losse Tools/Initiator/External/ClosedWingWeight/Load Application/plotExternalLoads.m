function [] = plotExternalLoads(Model,PlotProperties)

breaks = 1;
for i = 1:length(Model.Names)
    Beams = getSurfaceBeams(Model,Model.Names{i});
    breaks = cat(1,breaks,Beams(end)+1);
end

minipage_width = 1;
fig_width = 0.475;
font_req_pt = 10;
font_size = font_req_pt / (minipage_width*fig_width);
fig_width = 10;
fig_height = fig_width/2;
id_fin = 186;

PlotProperties.Saving =1;

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtForces(:,1),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$F_X$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalLoads_X')
%     print('-dpng','Figures/ExternalLoads_X')
% end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtForces(:,2),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$F_Y$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalLoads_Y')
%     print('-dpng','Figures/ExternalLoads_Y')
% end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtForces(:,3),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$F_Z$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalLoads_Z')
%     print('-dpng','Figures/ExternalLoads_Z')
% end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtMoments(:,1),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$M_X$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalMoments_X')
%     print('-dpng','Figures/ExternalMoments_X')
% end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtMoments(:,2),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$M_Y$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalMoments_Y')
%     print('-dpng','Figures/ExternalMoments_Y')
% end

figure()
set(gca,'fontsize',font_size)
set(gcf, 'PaperPositionMode', 'manual');
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
hold on
plot(1:length(Model.NodeTypes),Model.ExtMoments(:,3),'-','linewidth',PlotProperties.LineWidth)
for i = 1:length(breaks)
    plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
end
plot([id_fin id_fin],ylim,'--','linewidth',PlotProperties.LineWidth/2)
xlabel('Node id [-]','Interpreter','latex')
ylabel('$M_Z$ [N]','Interpreter','latex')
grid on
all_text = findall(gcf, 'Type', 'Text');
    set(all_text, 'FontSize', font_size);
% if PlotProperties.Saving == 1
%     print('-depsc','Figures/ExternalMoments_Z')
%     print('-dpng','Figures/ExternalMoments_Z')
% end

Positions = [];
for i = 1:length(Model.NodeTypes)
    Positions = cat(1,Positions,getGlobalNodePos(Model,i));
end

figure()
hold on
quiver3(Positions(:,1),Positions(:,2),Positions(:,3), ...
    Model.ExtForces(:,1),Model.ExtForces(:,2),Model.ExtForces(:,3),0.5)
plot3(Positions(:,1),Positions(:,2),Positions(:,3))
xlabel('x-location [m]','fontsize',PlotProperties.FSlabel)
ylabel('y-location [m]','fontsize',PlotProperties.FSlabel)
zlabel('z-location [m]','fontsize',PlotProperties.FSlabel)
axis equal

figure()
hold on
quiver3(Positions(:,1),Positions(:,2),Positions(:,3), ...
    Model.ExtMoments(:,1),Model.ExtMoments(:,2),Model.ExtMoments(:,3),0.5)
plot3(Positions(:,1),Positions(:,2),Positions(:,3))
xlabel('x-location [m]','fontsize',PlotProperties.FSlabel)
ylabel('y-location [m]','fontsize',PlotProperties.FSlabel)
zlabel('z-location [m]','fontsize',PlotProperties.FSlabel)
axis equal
end


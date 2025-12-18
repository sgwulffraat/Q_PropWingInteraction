function [] = plotGlobalLoads(Model,PlotProperties)

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,1),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global forces in global x-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalLoads_X')
    print('-dpng','Figures/GlobalLoads_X')
end

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,2),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global forces in global y-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalLoads_Y')
    print('-dpng','Figures/GlobalLoads_Y')
end

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,3),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global forces in global z-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalLoads_Z')
    print('-dpng','Figures/GlobalLoads_Z')
end

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,4),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global moments around global x-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalMoments_X')
    print('-dpng','Figures/GlobalMoments_X')
end

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,5),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global moments around global y-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalMoments_Y')
    print('-dpng','Figures/GlobalMoments_Y')
end

figure()
plot(1:length(Model.l),Model.GlobalLoads(:,6),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Global moments around global z-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/GlobalMoments_Z')
    print('-dpng','Figures/GlobalMoments_Z')
end

end


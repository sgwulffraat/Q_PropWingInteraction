function [] = plotInternalLoads(Model,PlotProperties)

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,1),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal forces in local x-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalLoads_X')
    print('-dpng','Figures/InternalLoads_X')
end

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,2),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal forces in local y-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalLoads_Y')
    print('-dpng','Figures/InternalLoads_Y')
end

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,3),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal forces in local z-direction [N]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalLoads_Z')
    print('-dpng','Figures/InternalLoads_Z')
end

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,4),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal moments around local x-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalMoments_X')
    print('-dpng','Figures/InternalMoments_X')
end

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,5),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal moments around local y-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalMoments_Y')
    print('-dpng','Figures/InternalMoments_Y')
end

figure()
plot(1:length(Model.l),-Model.InternalLoads(1:2:end,6),'x-','linewidth',PlotProperties.LineWidth)
xlabel('Beam element id [-]','fontsize',PlotProperties.FSlabel)
ylabel('Internal moments around local z-direction [Nm]','fontsize',PlotProperties.FSlabel)
set(gca,'fontsize',PlotProperties.FSaxis)
grid on
if PlotProperties.Saving == 1
    print('-depsc','Figures/InternalMoments_Z')
    print('-dpng','Figures/InternalMoments_Z')
end

end


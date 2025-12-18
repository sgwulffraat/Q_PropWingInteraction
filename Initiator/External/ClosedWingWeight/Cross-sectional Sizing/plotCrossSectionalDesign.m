function [] = plotCrossSectionalDesign(Model,PlotProperties)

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

    if strcmp(Model.CrossSection,'quad')
    
        figure()
        set(gca,'fontsize',font_size)
        set(gcf, 'PaperPositionMode', 'manual');
        set(gcf, 'PaperUnits', 'inches');
        set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
        hold on
        plot(1:length(Model.l),Model.AAvg(:,1),'b-',1:length(Model.l),Model.AAvg(:,2),'r-','linewidth',PlotProperties.LineWidth)
        for i = 1:length(breaks)
            plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
        end
        plot([id_fin id_fin],ylim,'--r','linewidth',PlotProperties.LineWidth/2)
        xlabel('Beam element [-]','Interpreter','latex')
        ylabel('Boom area [m$^2$]','Interpreter','Latex')
        legend('A1','A2');
        grid on
        all_text = findall(gcf, 'Type', 'Text');
            set(all_text, 'FontSize', font_size);
        if PlotProperties.Saving == 1
            print('-depsc','Figures/BoomAreas')
            print('-dpng','Figures/BoomAreas')
        end

        figure()
        set(gca,'fontsize',font_size)
        set(gcf, 'PaperPositionMode', 'manual');
        set(gcf, 'PaperUnits', 'inches');
        set(gcf, 'PaperPosition', [0 0 fig_width fig_height]);
        hold on
        plot(1:length(Model.l),Model.tAvg(:,1),'b-',1:length(Model.l),Model.tAvg(:,2),'r-',1:length(Model.l),Model.tAvg(:,3),'k-',1:length(Model.l),Model.tAvg(:,4),'g-','linewidth',PlotProperties.LineWidth)
        for i = 1:length(breaks)
            plot([breaks(i) breaks(i)],ylim,'--k','linewidth',PlotProperties.LineWidth/2)
        end
        plot([id_fin id_fin],ylim,'--r','linewidth',PlotProperties.LineWidth/2)
        xlabel('Beam element [-]','Interpreter','latex')
        ylabel('Skin thickness [m]','Interpreter','Latex')
        legend('t1','t2','t3','t4');
        grid on
        all_text = findall(gcf, 'Type', 'Text');
            set(all_text, 'FontSize', font_size);
        if PlotProperties.Saving == 1
            print('-depsc','Figures/SkinThicknesses')
            print('-dpng','Figures/SkinThicknesses')
        end

    elseif strcmp(Model.CrossSection,'hex')

        figure()
        plot(1:length(Model.l),Model.AAvg(:,1),'bx-',1:length(Model.l),Model.AAvg(:,2),'rx-',1:length(Model.l),Model.AAvg(:,3),'gx-','linewidth',PlotProperties.LineWidth)
        xlabel('Node id [-]','fontsize',PlotProperties.FSlabel)
        ylabel('Boom area [m2]','fontsize',PlotProperties.FSlabel)
        leg = legend('A1','A2','A3');
        set(leg,'fontsize',PlotProperties.FSlegend) 
        set(gca,'fontsize',PlotProperties.FSaxis)
        grid on
        if PlotProperties.Saving == 1
            print('-depsc','Figures/BoomAreas')
            print('-dpng','Figures/BoomAreas')
        end

        figure()
        plot(1:length(Model.l),Model.tAvg(:,1),'bx-',1:length(Model.l),Model.tAvg(:,2),'rx-',...
            1:length(Model.l),Model.tAvg(:,3),'gx-',1:length(Model.l),Model.tAvg(:,4),'cx-','linewidth',PlotProperties.LineWidth)
        xlabel('Node id [-]','fontsize',PlotProperties.FSlabel)
        ylabel('Skin thicknesses [m]','fontsize',PlotProperties.FSlabel)
        leg = legend('t1','t2','t3','t4');
        set(leg,'fontsize',PlotProperties.FSlegend) 
        set(gca,'fontsize',PlotProperties.FSaxis)
        grid on
        if PlotProperties.Saving == 1
            print('-depsc','Figures/SkinThicknesses')
            print('-dpng','Figures/SkinThicknesses')
        end
    end

end


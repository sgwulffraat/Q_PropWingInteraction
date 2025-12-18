function run(obj)
M=linspace(0.4,1.0,101);

% Calculates Wing CDw
MainWing = obj.Aircraft.findPart('MainWing');
Type=obj.Aircraft.Type;
switch Type
    case {'Conventional','ThreeSurface','Canard','Bizjet','DUUC'}
        % Calculates Wing CDw
        Sref=obj.Aircraft.Reference.Area;
        Wing=MainWing;
        [CDw_wing]=WingWaveDragTransonic(obj,Wing,M);
        TCDw_wing=CDw_wing.TCDw;
        % Calculates Fuselage CDw
        [CDw_fus,Geom_int,AreaDist] = FuselageWaveDragTransonic(obj,M);
        TCDw_fus=CDw_fus.CDw*CDw_fus.S_pi/Sref;
        TCDw=TCDw_wing+TCDw_fus;
    case 'Prandtl'
        % Calculates Wing CDw
        Sref=MainWing.planform;
        Wing=MainWing.FrontWing;
        [CDw_FrontWing]=WingWaveDragTransonic(obj,Wing,M);
        SrefFW=Wing.planform;
        Wing=MainWing.RearWing;
        [CDw_RearWing]=WingWaveDragTransonic(obj,Wing,M);
        SrefRW=Wing.planform;
        TCDw_Front=CDw_FrontWing.TCDw*SrefFW/Sref;
        TCDw_Rear=CDw_RearWing.TCDw*SrefRW/Sref;
        TCDw_wing=TCDw_Front+TCDw_Rear;
        % Calculates Fuselage CDw
        [CDw_fus,Geom_int,AreaDist] = FuselageWaveDragTransonic(obj,M);
        TCDw_fus=CDw_fus.CDw*CDw_fus.S_pi/Sref;
        TCDw=TCDw_wing+TCDw_fus;
    case {'OvalBlendedWingBody'}
        % Calculates Wing CDw
        % Left wing
        Wing=MainWing{1};
        try
            SrefLW=Wing.planform;
        catch
            N = length(Wing.Sections)-1;
            Areas = zeros(1,N);
            for i = 1:N
                cr = Wing.Sections(i).Chord;
                ct = Wing.Sections(i+1).Chord;
                l = Wing.Sections(i+1).Position(2) - ...
                    Wing.Sections(i).Position(2);
                Areas(i) = 0.5*l*(cr+ct);
            end
            SrefLW=sum(Areas);
        end
        [CDw_LeftWing]=WingWaveDragTransonic(obj,Wing,M);
        % Right wing
        Wing=MainWing{2};
        try
            SrefRW=Wing.planform;
        catch
            N = length(Wing.Sections)-1;
            Areas = zeros(1,N);
            for i = 1:N
                cr = Wing.Sections(i).Chord;
                ct = Wing.Sections(i+1).Chord;
                l = Wing.Sections(i+1).Position(2) - ...
                    Wing.Sections(i).Position(2);
                Areas(i) = 0.5*l*(cr+ct);
            end
            SrefRW=sum(Areas);
        end
        [CDw_RightWing]=WingWaveDragTransonic(obj,Wing,M);
        
        Sref=SrefLW+SrefRW;
        TCDw_Left=CDw_LeftWing.TCDw*SrefLW/Sref;
        TCDw_Right=CDw_RightWing.TCDw*SrefRW/Sref;
        TCDw_wing=TCDw_Left+TCDw_Right;
        % Calculates Fuselage CDw
        TCDw_fus=zeros(size(TCDw_wing));
        TCDw=TCDw_wing;
    case 'BlendedWingBody'
        Sref = obj.Aircraft.Reference.Area;
        % Calculates Fuselage CDw
        [CDw_fus,Geom_int,AreaDist] = FuselageWaveDragTransonic(obj,M);
        TCDw_fus=CDw_fus.CDw*CDw_fus.S_pi/Sref;
        
        % Calculates Wing CDw
        Wing=MainWing;
        [CDw_wing]=WingWaveDragTransonic(obj,Wing,M);
        TCDw_wing=CDw_wing.TCDw*CDw_wing.Sref/Sref; 
        
        TCDw=TCDw_wing+TCDw_fus;
end
[Mdd,TCDwMdd]=obj.FindMdd(M,TCDw,obj);
max(gradient(TCDw,M));
% Cruise conditions
Mcruise=obj.Aircraft.Requirements.CruiseMach;
% obj.Results.CDw_wing=TCDw_wing;
% obj.Results.CDw_fus=TCDw_fus;
% obj.Results.CDw=TCDw;
% obj.Results.M=M;
% obj.Results.Mdd=Mdd;
if ~all(isnan(TCDw))
    TCDwMcruise=interp1(M(~isnan(TCDw)),TCDw(~isnan(TCDw)),Mcruise,'pchip');
    obj.Results.TCDw_cruise=TCDwMcruise;
    
    p = obj.Controller.getFigure(124);
    p.Name = 'Wave Drag Estimation';
    hold off
    plot(M,TCDw)
    hold on
    ax = gca;
    xAxis0 = ax.XLim(1);
    yAxis0 = ax.YLim(1);
    plot([Mcruise Mcruise xAxis0],[yAxis0 TCDwMcruise TCDwMcruise],'r--')
    xlabel('Mach [-]')
    ylabel('Wave drag [-]')
    
    p = obj.Controller.getFigure(125);
    clf
    p.Name = 'Cross sectional area distribution';
    hold on
    leg = [];
    for h = 1:length(AreaDist)
        if ~isempty(AreaDist{h,1}.Si)
            plot(AreaDist{h,1}.xa,AreaDist{h,1}.Si)
            leg = [leg AreaDist(h,2)];
        end
    end
    plot(AreaDist{end,1}.xa,AreaDist{end,1}.Sa,'k','linewidth',1.5)
    leg = [leg {'Combined'}];
    xlabel('Fuselage station [-]')
    ylabel('Cross-sectional area (S/l_{max}^2) [-]')
    legend(leg)
    
else
    prevRes = obj.Controller.getModuleResults('WaveDragEstimation');
    if ~isempty(fieldnames(prevRes))
        warning('Wave drag estimation failed, using previous result')
%         keyboard
        obj.Results.TCDw_cruise = prevRes.TCDw_cruise;
    else
        obj.Results.TCDw_cruise=NaN;
    end
end
% Aircraft=obj.Aircraft;
% save('wing.mat','Wing','Aircraft')
% global WingWaveDragMethodtest  CL_destest
% name=strcat(obj.Aircraft.Name,'-C_L',num2str(CL_destest),'-',WingWaveDragMethodtest,'.mat');%'Boeing 737-800-C_L0.2-Delta.mat'
% save(name,'CDw_wing','CDw_fus','TCDw')

% global makeplots
% if makeplots
%     % Deffining colors and line styles for plots
%     TU_Cyaan=[0 87 170]/255;
%     TU_Hemelblauw=[110 187 213]/255;
%     TU_Paars=[29 028 115]/255;
%     TU_Oranje=[230 70 22]/255;
%     TU_Geel=[255 96 0]/255;
%     TU_Rood=[226 26 26]/255;
%     TU_Groen=[0 136 145]/255;
%     TU_Helgroen=[165 202 26]/255;
%     TU_Warmpaars=[109 23 127]/255;
%     TU_Grijsgroen=[107 134 137]/255;
%     
%     Color1=TU_Cyaan;
%     Color2=TU_Hemelblauw;
%     Color3=TU_Helgroen;
%     Color4=TU_Warmpaars;
%     Color5=TU_Geel;
%     Color6=TU_Grijsgroen;
%     Color7=TU_Groen;
%     ColorTU=vertcat(Color1,Color2,Color3,Color4,Color5,Color6,Color7);
%     LineStyle={'--';'-';':';'-.'};
% 
%     % Plots wave drag of the wings, fuselage, Mdd and Mcruise
%     WaveDragPlot = figure();
%     % Wing wave drag
%     switch Type
%         case {'Conventional','ThreeSurface','OvalBlendedWingBody','BlendedWingBody','Canard','Bizjet'}
%             WDP=plot(M,TCDw_wing);
%             set(WDP(1),'Color',Color2);
%         case 'Prandtl'
%             WDP=plot(M,TCDw_wing,...
%                 M,TCDw_Front,...
%                 M,TCDw_Rear);
%             set(WDP(1),'Color',Color2);
%             set(WDP(2),'Color',Color3);
%             set(WDP(3),'Color',Color4);
%     end
%     hold on
%     % Fuselage wave drag
%     WDP=plot(M,TCDw_fus);
%     set(WDP(1),'Color',Color5);
%     % Total wave drag
%     WDP1=plot(M,TCDw);
%     set(WDP1(1),'Color',[0 0 0]);
%     hold on
%     % Mcruise
%     line([Mcruise Mcruise],ylim,'Color',Color6,'LineStyle','--')
%     % Mdd
%     line([Mdd Mdd],ylim,'Color',Color7,'LineStyle',':')
%     hold off
%     switch Type
%                 case {'Conventional','ThreeSurface','OvalBlendedWingBody','BlendedWingBody','Bizjet'}
%             leg=legend({'Wing $C_{D_w}$';...
%                 'Fuselage $C_{D_w}$';...
%                 'Total $C_{D_w}$';...
%                 '$M_\mathrm{cruise}$';...
%                 '$M_\mathrm{dd}$'});
%         case 'Prandtl'
%             leg=legend({'Wing Total $C_{D_w}$';...
%                 'Front Wing $C_{D_w}$';...
%                 'Rear Wing $C_{D_w}$';...
%                 'Fuselage $C_{D_w}$';...
%                 'Total $C_{D_w}$';...
%                 '$M_\mathrm{cruise}$';...
%                 '$M_\mathrm{dd}$'});
%     end
%     legend boxoff
%     uistack(WDP1,'top')
%     set(leg,'Location','NorthWest','Interpreter','Latex')
% %         case {'Conventional','ThreeSurface','OvalBlendedWingBody','BlendedWingBody','Canard','Bizjet'}
% %             leg=legend({'Wing C_{D_w}';...
% %                 'Fuselage C_{D_w}';...
% %                 'Total C_{D_w}';...
% %                 'M_{cruise}';...
% %                 'M_{dd}'});
% %         case 'Prandtl'
% %             leg=legend({'Wing Total C_{D_w}';...
% %                 'Front Wing C_{D_w}';...
% %                 'Rear Wing C_{D_w}';...
% %                 'Fuselage C_{D_w}';...
% %                 'Total C_{D_w}';...
% %                 'M_{cruise}';...
% %                 'M_{dd}'});
% %     end
% %     legend boxoff
% %     uistack(WDP1,'top')
% %     set(leg,'Location','NorthWest')
% %     title(strcat('Wave Drag'))
%     xlabel('Free stream Mach number, $M_\infty$ $(\sim)$','Interpreter','Latex')
%     ylabel('Wave drag coefficient, $C_{D_w}$ $(\sim)$','Interpreter','Latex')
% %     xlabel('Free stream Mach number, M_\infty (~)')
% %     ylabel('Wave drag coefficient, C_{D_w} (~)')
%     xlim([0.6 1])
%     if ~isnan(TCDwMdd)
%         ylim([-0.001 max([ceil(TCDwMcruise*100)/100 ceil(TCDwMdd*100)/100])])
%     end
%     PlotTool.addPlot(WaveDragPlot,'Wave drag estimation',class(obj));
%     
%     
%     set(gcf, 'Units','centimeters', 'Position',[0 0 15 10])
%     set(gcf, 'PaperPositionMode','auto')
%     print('PlotWaveDragEstimation','-depsc','-tiff')%%%%%%%%%%%%%
% %     save('GeomTest','Geom_int')%%%%%%%%%%
%     
%     switch Type
%         case {'Conventional','ThreeSurface','Prandtl','Canard','Bizjet'}
%             % Plots Geometry including the calculated intersections
%             Geom=figure();
%             defaultAlpha = 0.55;
%             for i=1:size(Geom_int,1)
%                 for j=1:size(Geom_int,2)
%                     if ~isempty(Geom_int{i,j}.X)
%                         if ~isfield(Geom_int{i,j},'Flag')
%                             FaceColor=ColorTU(1+rem(i,length(ColorTU)-1),:);
%                         else
%                             FaceColor=[1 0 0];
%                         end
%                         Aircraft3D=surface(Geom_int{i,j}.X,Geom_int{i,j}.Y,Geom_int{i,j}.Z,...
%                             'FaceColor',FaceColor,...
%                             'EdgeColor','none',...
%                             'FaceAlpha',defaultAlpha);
%                     end
%                     hold on
%                 end
%             end
%             hold off
%             view([-1 -1 1])
%             axis tight
%             axis equal
%             axis off
%             PlotTool.addPlot(Geom,'Aircraft 3D',class(obj));
% %             set(gcf, 'Units','centimeters', 'Position',[0 0 30 25])
% %             set(gcf, 'PaperPositionMode','auto')
% %             print('PlotAircraft3D','-depsc','-tiff')%%%%%%%%%%%%%
%             
%             
%             % Plots Area distribution
%             AreaDistPlot=figure();
%             for i=1:length(AreaDist)
%                 if ~isempty(AreaDist{i, 1}.xa)
%                     x=AreaDist{i, 1}.xa;
%                     S=AreaDist{i, 1}.Sa;
%                     S(isnan(AreaDist{i, 1}.Si))=NaN;
%                     ADP=plot(x,S);
%                     LegendText{i}=AreaDist{i, 2};
%                     Color=ColorTU(1+rem(i,length(ColorTU)-1),:);
%                     LStyle=LineStyle{1+rem(i,length(LineStyle)-1)};
%                     set(ADP(1),'Color',Color,'LineStyle',LStyle,'LineWidth',1.5);
%                     hold on
%                 end
%             end
%             hold off
%             LegendText( cellfun(@isempty,LegendText) )=[];
%             leg=legend(LegendText);
%             legend boxoff
%             set(leg,'Location','South')
%             
%                         xlabel('Longitudinal position, $\frac{x}{l}$ $(\sim)$','Interpreter','Latex')
%             ylabel('Cross sectional area, $\frac{S}{l^2}$ $(\sim)$','Interpreter','Latex')
%             PlotTool.addPlot(AreaDistPlot,'Area Distribution',class(obj));
%             set(gcf, 'Units','centimeters', 'Position',[0 0 20 8])
%             set(gcf, 'PaperPositionMode','auto')
%             print(AreaDistPlot,'PlotAreaDistribution','-dpng','-r300')
% %             xlabel('Longitudinal position, x/l (~)')
% %             ylabel('Cross sectional area, S/l^2 (~)')
% %             PlotTool.addPlot(AreaDistPlot,'Area Distribution',class(obj));
% %             set(gcf, 'Units','centimeters', 'Position',[0 0 20 8])
% %             set(gcf, 'PaperPositionMode','auto')
% %             print(AreaDistPlot,'PlotAreaDistribution','-depsc','-tiff')%%%%
%     end
% end
run@AnalysisModule(obj);
end

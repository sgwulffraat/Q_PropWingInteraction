function handle = plotConvergence(obj,iteration,MAlog,C25log,handle,MTOMs,FFs,Errors,parameters)

% Standard colors used in Matlab 2015
blue = [0 0.4470 0.7410];
orange = [0.8500 0.3250 0.0980];
yellow = [0.9290, 0.6940, 0.1250];
purple = [0.4940 0.1840 0.5560];
green = [0.4660 0.6740 0.1880];

if strcmp(obj.Aircraft.Type, 'DUUC')
    Nrows = 3;
else
    Nrows = 2;
end
    

% Instantiate the plot figure
if iteration == 0 || ~isgraphics(handle)
    handle=obj.Controller.getFigure(1);
    set(handle,'Name',['Convergence ' obj.Aircraft.Name]);
    ScreenSize = get(0,'ScreenSize');
    set(handle,'Position',[ceil(0.15*ScreenSize(3)),ceil(0.15*ScreenSize(4)),ceil(0.7*ScreenSize(3)),ceil(0.7*ScreenSize(4))]);

    ErrorFig = subplot(Nrows,2,1);
    set(ErrorFig,'Tag','Errors')
    xlabel('Iteration step')
    ylabel('Error in MTOM [-]')
    axis([-inf inf 0 inf])
	ErrorFig.YScale = 'log';

    MTOMFig = subplot(Nrows,2,2);
    set(MTOMFig,'Tag','MTOMs')
    xlabel('Iteration step')
    ylabel('MTOM [t]')
    
    FFFig = subplot(Nrows,2,3);
    set(FFFig,'Tag','FFs')
    xlabel('Iteration step')
    ylabel('Fuel Fraction Total [-]')

    Ax = subplot(Nrows,2,4);
    LD = obj.Aircraft.PerformanceParameters.LDmax;
    if isfield(obj.Aircraft.PerformanceParameters,'SFC')
        SFC = obj.Aircraft.PerformanceParameters.SFC;
        unit = 'SFC [lbs/lbf/hr]';
    else
        SFC = obj.Aircraft.PerformanceParameters.BSFC/1000;
        unit = 'SFC [kg/kwh]';
    end
    [parameterFig,LDline,SFCline] = plotyy(Ax,0,LD,0,SFC,'plot');
    LDline.Marker = 'o';
    SFCline.Marker = 'x';
    set(parameterFig(1),'Tag','LD','YColor','k')
    set(parameterFig(2),'Tag','SFC','YColor','k')
    xlabel('Iteration step')
    ylabel(parameterFig(1),'LDmax [-]')
    ylabel(parameterFig(2),unit)
    
    
    % DUUC specific plots
    if strcmp(obj.Aircraft.Type, 'DUUC')    
        % Wing position subplot
        fig_wing = subplot(Nrows,2,5);
        set(fig_wing,'Tag','Wing_position')
        xlabel('Iteration step')
        ylabel('x_{wing} / l_{fuselage}  [-]')
        % Duct aspect ratio subplot
        fig_AR = subplot(Nrows,2,6);
        set(fig_AR,'Tag','AR_duct')
        xlabel('Iteration step')
        ylabel('AR_{duct} [-]') 
    end
    
end

if iteration > 0
    % Get subplots
    % THIS ONLY WORKS AS LONG AS THE ABOVE ORDER IS KEPT THE SAME
    childs = findobj(get(handle,'Children'),'type','Axes');
    if strcmp(obj.Aircraft.Type, 'DUUC')
        fig_wing = childs(2);
        fig_AR = childs(1);
        ErrorFig = childs(7);
        MTOMFig = childs(6);
        FFFig = childs(5);
        LDFig = childs(4);
        SFCFig = childs(3);
    else
        ErrorFig = childs(5);
        MTOMFig = childs(4);
        FFFig = childs(3);
        LDFig = childs(2);
        SFCFig = childs(1);
    end
    % x-axis iteration counts
    iters = 1:iteration;
      
    %% Class 2 loop plots
    labels = {'Class 1','Class 2'};
        
    set(ErrorFig,'nextplot','replacechildren')
    plot(ErrorFig,iters,Errors.C2,'x-','Color',blue)

    set(MTOMFig,'nextplot','replacechildren')
    plot(MTOMFig,iters,MTOMs.C1./1e3,'o-','Color',orange)
    set(MTOMFig,'nextplot','add')
    plot(MTOMFig,iters,MTOMs.C2./1e3,'x-','Color',blue)

    set(FFFig,'nextplot','replacechildren')
    plot(FFFig,iters,FFs.C1,'o-','Color',orange)
    set(FFFig,'nextplot','add')
    plot(FFFig,iters,FFs.C2,'x-','Color',blue)

    set(LDFig,'nextplot','replacechildren')
    plot(LDFig,[0 iters],parameters.LD,'-o','Color',blue);
    set(SFCFig,'nextplot','replacechildren')
    plot(SFCFig,[0 iters],parameters.SFC,'-x','Color',orange);
    
    
    if strcmp(obj.Aircraft.Type, 'DUUC')
        set(fig_wing,'nextplot','replacechildren')
        plot(fig_wing,iters,parameters.MainWingXPosition,'-o','Color',blue);
        set(fig_AR,'nextplot','replacechildren')
        plot(fig_AR,iters,parameters.ARduct,'-o','Color',blue);
    end
    %% Mission Analysis loop plots
    
    if any(MAlog)
        labels = {labels{:}, 'MA'};
        MAits = iters(MAlog);
        
        set(ErrorFig,'nextplot','add')
        plot(ErrorFig,MAits,Errors.MA,'s-','Color',yellow)
        set(MTOMFig,'nextplot','add')
        plot(MTOMFig,MAits,MTOMs.MA/1e3,'s-','Color',yellow)
        set(FFFig,'nextplot','add')
        plot(FFFig,MAits,FFs.MA,'s-','Color',yellow)
    end
    
    % Update subplot property
    legend(FFFig,labels{:},'location','best') % C2.5 never included

    
    %% Class 2.5 loop plots
    
    if any(C25log)
        labels = {labels{:}, 'Class 2.5'};
        C25its = iters(C25log);
        
        set(ErrorFig,'nextplot','add')
        plot(ErrorFig,C25its,Errors.C25,'d-','Color',green)
        set(MTOMFig,'nextplot','add')
        plot(MTOMFig,C25its,MTOMs.C25/1e3,'d-','Color',green)
    end
    
    %% Update subplot properties
    
    legend(MTOMFig,labels{:},'location','best')
    legend(ErrorFig,labels{2:end},'location','best') % C1 never included
    legend(LDFig,'LDmax','SFC','location','best') % Should be on SFCFig too, but Matlab is weird

    maxShow = obj.Controller.getSetting('DCshowIterations');
    showIterations = [max(0,iteration-maxShow), iteration+1];
	LDrange = (floor(min(parameters.LD))-1):(ceil(max(parameters.LD))+1);
	SFCrange = linspace(0,1,11);

    set(ErrorFig,'XTick',iters,'XLim',showIterations)
    set(MTOMFig,'XTick',iters,'XLim',showIterations)
    set(FFFig,'XTick',iters,'XLim',showIterations)
    set(LDFig,'XTick',[0 iters],'YTick',LDrange,'XLim',showIterations,'YLim',[min(LDrange),max(LDrange)]);
    set(SFCFig,'XTick',[0 iters],'YTick',SFCrange,'XLim',showIterations,'YLim',[min(SFCrange),max(SFCrange)]);
    if strcmp(obj.Aircraft.Type, 'DUUC')
        set(fig_wing,'XTick',iters,'XLim',showIterations, 'Ylim', [min(parameters.MainWingXPosition)-0.1 max(parameters.MainWingXPosition)+0.1]);
        set(fig_AR,'XTick',iters,'XLim',showIterations,'Ylim', [round(min(parameters.ARduct)-0.05,2) round(max(parameters.ARduct)+0.05,2)]);
    end
end
pause(0.001) % To ensure plot is up-to-date
end
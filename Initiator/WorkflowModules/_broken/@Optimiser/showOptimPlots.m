%%% Shows optimisation plots
function showOptimPlots(obj,varargin)

if isempty(fieldnames(obj.Results.Optimisation))
    obj.showMessage('No optimisation data found');
    return;
end

% do not show figures
vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'on');

acname = obj.Results.Optimisation.Original.Aircraft.Name;

%% objective value history
bestObjValues = [];

for i=1:length(obj.Results.Optimisation.ObjEvals)
	if i==1
        bestObjValues(i) = obj.Results.Optimisation.ObjEvals(1).ObjValue;
    else
        bestObjValues(i) = min([obj.Results.Optimisation.ObjEvals(i).ObjValue bestObjValues(i-1)]);
	end
end

h = figure();
hold on;
grid on;
plot(1:length(obj.Results.Optimisation.ObjEvals),bestObjValues);
ylabel(sprintf('Objective function (%s)',obj.Results.Optimisation.Labels.Objectives{1}));
xlabel('Function evaluation')
title(sprintf('%s - Objective function history',acname))
PlotTool.addPlot(h,'Objective_history',class(obj));

%% constraints history
if ~isempty(obj.Results.Optimisation.ConEvals)
    
    labels = {'Inequality','Equality'};
    fields = {'ConInEq','ConEq'};
    
    for j=1:length(fields)
        % skip if empty
        if isempty(obj.Results.Optimisation.ConEvals(1).(fields{j}))
            continue;
        end
        
        n = length(obj.Results.Optimisation.ConEvals);
        history = [];

        for i=1:n
            history(i,:) = obj.Results.Optimisation.ConEvals(i).(fields{j});
        end
        
        h = figure();
        hold on;
        grid on;
        plot(1:length(history),history);
        ylabel('Constraint value');
        xlabel('Function evaluation')
        title(sprintf('%s - %s constraints history',acname,labels{j}))
        PlotTool.addPlot(h,sprintf('%s_history',labels{j}),class(obj));        
    end
end

%% Weight plots

if moduleHasResults(obj,'Class25WeightEstimation')
    weightMethod = 'Class25WeightEstimation';
elseif moduleHasResults(obj,'Class2WeightEstimation')
    weightMethod = 'Class2WeightEstimation';
else 
    weightMethod = '';
end

if ~isempty(weightMethod)
    % fuel
    dataOrig = obj.Results.Optimisation.Original.Modules.(weightMethod).MTOMMission;
    dataOpt  = obj.Results.Optimisation.Final.Modules.(weightMethod).MTOMMission;
    
    names = fliplr({'MTOM','OEM','ZFM','MLM','PLM'});

    opt.xlabel = 'Change in mass [%]';
    opt.ylabel = 'Aircraft masses';
    opt.title  = sprintf('%s - Change in masses',acname);
    opt.names  = names;
    opt.rgb    = [0 1 0;1 0 0];

    showGradientBarPlot(calcDiff(dataOrig,dataOpt,names),opt);
    PlotTool.addPlot(h,strcat(weightMethod,'_total'),class(obj)); 
    
    % part masses
    dataOrig = obj.Results.Optimisation.Original.Modules.(weightMethod).Parts;
    dataOpt  = obj.Results.Optimisation.Final.Modules.(weightMethod).Parts;
    names    = fliplr(fieldnames(dataOrig));
    dataDiff = [];
    opt.names = {};

    for i=1:length(names)
        if isfield(dataOrig.(names{i}),'Mass') && isfield(dataOpt.(names{i}),'Mass')
            x(1) = dataOrig.(names{i}).Mass;
            x(2) = dataOpt.(names{i}).Mass;
            dataDiff(end+1) = (x(2) - x(1))/x(1)*100;
            opt.names{end+1} = names{i};
        end
    end

    opt.xlabel = 'Change in part mass [%]';
    opt.ylabel = 'Aircraft parts  masses';
    opt.title  = sprintf('%s - Change in part masses',acname);
    opt.rgb    = [0 1 0;1 0 0];

    showGradientBarPlot(dataDiff,opt);
    PlotTool.addPlot(h,strcat(weightMethod,'_parts'),class(obj));
    
    % fuel
    dataOrig = obj.Results.Optimisation.Original.Modules.(weightMethod).MTOMMission;
    dataOpt  = obj.Results.Optimisation.Final.Modules.(weightMethod).MTOMMission;
    
    names = fliplr({'FM','MissionFM','ReserveFM','MaxFM'});
    
    opt.xlabel = 'Change in fuel mass [%]';
    opt.ylabel = 'Aircraft fuel masses';
    opt.title  = sprintf('%s - Change in fuel masses',acname);
    opt.names  = names;
    opt.rgb    = [1 0 0;0 1 0];

    showGradientBarPlot(calcDiff(dataOrig,dataOpt,names),opt);
    PlotTool.addPlot(h,strcat(weightMethod,'_fuel'),class(obj)); 
end


%% Performance plots

if moduleHasResults(obj,'PerformanceEstimation')
    % KPI
    dataOrig = obj.Results.Optimisation.Original.Modules.PerformanceEstimation.KPI;
    dataOpt  = obj.Results.Optimisation.Final.Modules.PerformanceEstimation.KPI;

    dataOrig.CruiseLD = obj.Results.Optimisation.Original.Modules.PerformanceEstimation.CruiseLD;
    dataOpt.CruiseLD  = obj.Results.Optimisation.Final.Modules.PerformanceEstimation.CruiseLD;

    names = fliplr({'PRE','CruiseLD','PayloadEfficiency','X','VEM','VEO','VEOPX','VEMPX'});

    opt.xlabel = 'Change in KPI [%]';
    opt.ylabel = 'KPI';
    opt.title  = sprintf('%s - Change in KPI',acname);
    opt.names  = names;
    opt.rgb    = [1 0 0;0 1 0];

    h = showGradientBarPlot(calcDiff(dataOrig,dataOpt,names),opt);
    PlotTool.addPlot(h,'PerformanceEstimation_KPI',class(obj));
    
    % Range
    dataOrig = obj.Results.Optimisation.Original.Modules.PerformanceEstimation;
    dataOpt  = obj.Results.Optimisation.Final.Modules.PerformanceEstimation;

    names = fliplr({'HarmonicRange','MaxPassengerRange','MaxFuelRange','FerryRange'});

    opt.xlabel = 'Change in range [%]';
    opt.ylabel = 'Range';
    opt.title  = sprintf('%s - Change in range',acname);
    opt.names  = names;
    opt.rgb    = [1 0 0;0 1 0];

    h = showGradientBarPlot(calcDiff(dataOrig,dataOpt,names),opt);
    PlotTool.addPlot(h,'PerformanceEstimation_range',class(obj));    
end

%% front/side/top view comparison
if ~isfield(obj.Results.Optimisation.Original,'FigureFile')
    obj.Results.Optimisation.Original.FigureFile = '';
end

if ~isfield(obj.Results.Optimisation.Final,'FigureFile')
    obj.Results.Optimisation.Final.FigureFile = '';
end
    
origFigure  = strcat(obj.ResultsDirectory,obj.Results.Optimisation.Original.FigureFile);
finalFigure = strcat(obj.ResultsDirectory,obj.Results.Optimisation.Final.FigureFile);

if exist(origFigure,'file') == 2 && exist(finalFigure,'file') == 2

    mainPart = obj.Results.Optimisation.Final.Aircraft.MainPart;
    colors = [255 51 51;51 255 51]/255;
    xDispl = [0 0];
    yDispl = [0 0];
    zDispl = [0 0];

    switch (mainPart)
        case 'Fuselage'
            xDispl(1) = 0.05*obj.Results.Optimisation.Original.Aircraft.Parts.Fuselage.Length;
            xDispl(2) = 0.05*obj.Results.Optimisation.Final.Aircraft.Parts.Fuselage.Length;

            zDispl(1) = 1.20*max(obj.Results.Optimisation.Original.Aircraft.Parts.Fuselage.CenterSection);
            zDispl(2) = 1.20*max(obj.Results.Optimisation.Final.Aircraft.Parts.Fuselage.CenterSection);        
        otherwise
            warning('Optimiser:showOptimPlots','No implementation for aircraft with mainpart %s',mainPart);
    end

    vis = get(0, 'DefaultFigureVisible');
    set(0, 'DefaultFigureVisible', 'off');

    fig{1} = hgload(origFigure);
    fig{2} = hgload(finalFigure);
    ax{1}  = get(fig{1},'Children');
    ax{2}  = get(fig{2},'Children');
    alphas = [0.6 0.3];
    views  = [0 0 1;-1 0 0;0 -1 0]; % top/front/side views
    viewDispl = views * 80;

    set(0, 'DefaultFigureVisible', 'on');

    for v=1:length(views);
        figure();
        hold on;
        axis equal off;
        view(views(v,:));

        for i=1:2
            children = get(ax{i},'Children');

            for j=1:length(children)
                if strcmpi(get(children(j),'Type'),'surface')
                    % substract original displacement to align the aircraft
                    x = get(children(j),'XData') - xDispl(i);
                    y = get(children(j),'YData') - yDispl(i);
                    z = get(children(j),'ZData') - zDispl(i);

                    % plot final aircraft in front of the original
                    if i == 2
                        x = x + viewDispl(v,1);
                        y = y + viewDispl(v,2);
                        z = z + viewDispl(v,3) .* 0.3;
                    end

                    surface(x,y,z,'FaceColor',colors(i,:),...
                                  'FaceAlpha',alphas(i),...
                                  'EdgeColor','none');
                end
            end
        end
    end
end

% restore setting
set(0, 'DefaultFigureVisible', vis);

end

%% create bar plot with gradient
function h = showGradientBarPlot(data,opt)

data(isnan(data)) = 0;

h = figure();
hold on;
grid on;
hb = barh(data,0.4);
xticks = get(gca,'XTick');
maxval = max(abs(xticks));
xlim([-maxval maxval]);
set(gca,'YTick',1:length(opt.names));
set(gca,'YTickLabel',opt.names);
xlabel(opt.xlabel);
ylabel(opt.ylabel)
title(opt.title);

% the colormap
Mc   = 16;
rgb  = opt.rgb; % 2x3 matrix with rgb values
Nc   = Mc*2+1; % number of colors, uneven so there is a neutral middle
cmap = [linspace(rgb(1,1),rgb(2,1),Nc)' linspace(rgb(1,2),rgb(2,2),Nc)' linspace(rgb(1,3),rgb(2,3),Nc)' ];
colormap(cmap);

% cdata
c = data;
set(get(hb,'children'),'cdata', c);
cmax = max(abs(c));
caxis([-cmax cmax]);
end

%% check for module results
function [b] = moduleHasResults(obj,moduleName)

b = isfield(obj.Results.Optimisation.Original.Modules,moduleName) && ...
    ~isempty(fieldnames(obj.Results.Optimisation.Original.Modules.(moduleName))) && ...
    isfield(obj.Results.Optimisation.Final.Modules,moduleName) && ... 
    ~isempty(fieldnames(obj.Results.Optimisation.Final.Modules.(moduleName)));
end

%% calculate difference between old and new values
function [delta] = calcDiff(old,new,fields)

for i=1:length(fields)
    if isfield(old,fields{i}) && isfield(new,fields{i})
        x(1) = old.(fields{i});
        x(2) = new.(fields{i});
        delta(i) = (x(2) - x(1))/x(1)*100;
    else
        warning('Optimiser:showOptimPlots','Field ''%s'' not found',fields{i});
    end
end

end
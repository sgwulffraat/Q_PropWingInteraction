%%% Shows the sensitivity analysis plots
function showSensPlots(obj)

initProblem(obj);

if isempty(fieldnames(obj.Results.Sensitivity))
    obj.showMessage('No sensitivity data found');
    return; 
end

vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'on');

% Currently only one sensitivity method
if strcmpi(obj.Results.Sensitivity.Method,'elemeffects')

    % sort ascending for bar plot
    [euclSorted,euclIdx] = sort(obj.Results.Sensitivity.Euclidean,2,'ascend');
    
    for i=1:size(obj.Results.Sensitivity.Ranks,1)
        sensIndex = euclSorted(i,:) ./ max(euclSorted(i,:)) * 100;
        labels1 = obj.Results.Sensitivity.Labels.DesignVars(euclIdx(i,:));
        labels2 = labels1;
        for j=1:length(labels1)
            labels1{j} = sprintf('%u. %s',length(labels1)-j+1,labels1{j});
            labels2{j} = sprintf('%s (%u)',labels2{j},length(labels2)-j+1);
        end
        
        % sigma vs. mu*
        h = figure();
        hold on;
        grid on;
        gscatter(obj.Results.Sensitivity.Mu_s(i,fliplr(euclIdx(i,:))),obj.Results.Sensitivity.Sigma(i,fliplr(euclIdx(i,:))),labels1');
        xlabel('Mean \mu^* (overall importance)');
        ylabel('Standard deviation \sigma (non-linearity/interaction)');
        title(sprintf('%s sensitivity analysis w.r.t %s',obj.Controller.Aircraft.Name,obj.Results.Sensitivity.Labels.Objectives{i}));
        legend(labels1(length(labels1):-1:1),'Location','NorthEastOutside');
%         xlim([0 max(obj.Results.Sensitivity.Mu_s(i,:))*1.1])
%         ylim([0 max(obj.Results.Sensitivity.Sigma(i,:))*1.1])
        PlotTool.addPlot(h,sprintf('Sensitivity_obj%u_analysis',i),class(obj));

        % euclidean
        h = figure();
        hold on;
        set(gca,'XGrid','on');
        barh(sensIndex,0.7,'FaceColor',[109 207 246]./255-0.1);
        set(gca,'YTick',1:length(labels2),'YTickLabel',labels2);
        title(sprintf('%s design vector sensitivity index w.r.t %s',obj.Controller.Aircraft.Name,obj.Results.Sensitivity.Labels.Objectives{i}));
        xlabel('Normalized sensitivity value [-]');
        ylim([0 length(labels2)+1]);
        ylabel('Design variables')
        set(gca, 'XTick', 0:10:100)
        PlotTool.addPlot(h,sprintf('Sensitivity_obj%u_ranking',i),class(obj));
    end

end

set(0, 'DefaultFigureVisible', vis);

end
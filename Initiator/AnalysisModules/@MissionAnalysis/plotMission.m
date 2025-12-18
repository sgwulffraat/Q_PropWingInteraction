function handle = plotMission(obj,S,Inputs)
% Small function to plot the mission progression in case of errors and at
% the end of the mission analysis. 

labels = {'Altitude','Range','Cruise Altitude','Aircraft mass','ZFM'};

handle = obj.Controller.getFigure(40+obj.number);
set(handle,'Name',sprintf('Mission Analysis %.0f',obj.number));
clf
% Plot height and range on the left, weight on the right
[hAx,LinesL,LinesR] = plotyy([S.t; S.t].'./3600, [S.h; S.R./1000].', S.t./3600, S.W./9.81/1000);
% Plot cruise altitude requirement
set(hAx(1),'nextplot','add')
plot(hAx(1),[0 S.t(end)/3600],repmat(obj.Aircraft.Requirements.Altitude,2,1),'--','Color',LinesL(1).Color)

set(hAx(2),'nextplot','add')
% Plot zero-fuel mass line
plot(hAx(2),[0 S.t(end)/3600],(S.W(1)/9.81-Inputs.FM*ones(2,1))/1000,'--','Color',LinesR(1).Color)

% Plot line at out-of-fuel time
FF = find(S.fakefuel,1,'first');
if ~isempty(FF)
    set(hAx(1),'nextplot','add')
    plot(hAx(1),repmat(S.t(FF)/3600,2,1),[0,S.R(FF)/1000],'--','Color',LinesL(2).Color)
    labels = {labels{1:3}, 'Out-of-fuel', labels{3:4}};
end

set(hAx(2),'YLim',[0 S.W(1)/9.81/900])
title(sprintf('%s mission progression',obj.MissionName))
xlabel('time [hrs]')
ylabel(hAx(1),'altitude & range [m & km]')
ylabel(hAx(2),'mass [tons]')
legend(labels{:},'location','best')
pause(0.001);

end
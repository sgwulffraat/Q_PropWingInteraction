function plotCGRange(obj,Masses,CGs,startM,startCG,paxM,cargoM,OpsBoundCGmin,OpsBoundCGmax)

% plot
    maxFuelCGPoints = CGs(end-1:end,:);
    maxFuelMPoints = Masses(end-1:end);
    CGs = CGs(1:end-2,:);
    Masses = Masses(1:end-2);
    idx = floor(length(Masses)/2);
    x1 = [startCG(1);CGs(1:idx,1)];
    m1 = [startM,Masses(1:idx)];
    x2 = [startCG(1);CGs(1+idx:end,1)];
    m2 = [startM,Masses(1+idx:end)];
    WingParts = obj.Aircraft.findPart('MainWing',true);
    [mac,macx] = WingParts{1}.meanAeroChord;
    x1 = (x1 - macx(1))/mac;
    x2 = (x2 - macx(1))/mac;
    x3 = (maxFuelCGPoints(:,1) - macx(1))/mac;
    if ~isempty(OpsBoundCGmin), x4 = (OpsBoundCGmin(:,1) - macx(1))/mac; end
    if ~isempty(OpsBoundCGmax), x5 = (OpsBoundCGmax(:,1) - macx(1))/mac; end
    m3 = maxFuelMPoints;
    
    lineXPos = max([x1;x2])*sign(max([x1;x2]))*1.1;
    Xspacing = (max([x1;x2]) - min([x1;x2]))/50;
    Yspacing = (max(m2) - min(m2)) / 100;
    
    figHandle = obj.Controller.getFigure;
    hold on
    plot(x1,m1);
    h3 = plot(x3,m3,'g');
    h2 = plot(x2,m2);
    hLegend = [h2 h3];
    LegendStr = {'Loading according to mission requirements',...
        'Loading maximum fuel mass'};
    
    xlabel('X_{pos w.r.t. MAC}/MAC [-]');
    ylabel('Mass [kg]');
    
    drawBracket(lineXPos,startM+Yspacing,paxM-startM-2*Yspacing,Xspacing,'Pax');
    drawBracket(lineXPos,paxM+Yspacing,cargoM-paxM-2*Yspacing,Xspacing,'Cargo');
    drawBracket(lineXPos,cargoM+Yspacing,Masses(end)-cargoM-2*Yspacing,Xspacing,'Fuel');
    
    
    if exist('x4','var') 
      h4 = plot([x4 x4],[Masses(1) Masses(end)],'--','Color',[1 0.5 0]);
      hLegend(end+1) = h4;
      LegendStr(end+1) = {'Forward ops bound, max nose gear load'};
    end
    if exist('x5','var')
      h5 = plot([x5 x5],[Masses(1) Masses(end)],'--','Color',[1 0 0]);
      hLegend(end+1) = h5;
      LegendStr(end+1) = {'Aft ops bound, min nose gear load'};
    end
    
    
    p = get(figHandle,'Position');
    p(4) = p(3)*1.1;
    p(2) = 50;
    set(figHandle,'Position',p);
    grid on
    hold off
    legend(hLegend,'String',LegendStr,'Location','NorthOutside');
    PlotTool.addPlot(figHandle,'Loading Diagram',class(obj));
end

function drawBracket(x,y,height,width,string)

line([x-width x],[y y],'Color',[0 0 0]);
line([x x],[y y+height],'Color',[0 0 0]);
line([x-width x],[y+height y+height],'Color',[0 0 0]);
text(x+width,y+height/2,string,'HorizontalAlignment','center','Rotation',270);

end
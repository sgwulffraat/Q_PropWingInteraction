
%% model
% in create booms use self

figure
hold on

% scatter booms
scatter3(localBoomXLocations(:,1),self.NodeLocations(1:end-1,2),localBoomZLocations(:,1), 'k')
scatter3(localBoomXLocations(:,2),self.NodeLocations(1:end-1,2),localBoomZLocations(:,2), 'k')
scatter3(localBoomXLocations(:,3),self.NodeLocations(1:end-1,2),localBoomZLocations(:,3), 'k')
scatter3(localBoomXLocations(:,4),self.NodeLocations(1:end-1,2),localBoomZLocations(:,4), 'k')

% plot wingbox root and tip
for x=1:2
    if x ==1
        y = 0; 
    else
        y = self.NodeLocations(end-1,2) ;
    end
    
plot3([self.WingboxPoints(1,x).Location(:,1); self.WingboxPoints(1,x).Location(1,1)],...
    [self.WingboxPoints(1,x).Location(:,2)+y; self.WingboxPoints(1,x).Location(1,2)+y],...
    [self.WingboxPoints(1,x).Location(:,3); self.WingboxPoints(1,x).Location(1,3) ] , 'k')

end

% plot corners
plot3(localBoomXLocations(:,1),self.NodeLocations(1:end-1,2),localBoomZLocations(:,1), 'k')
plot3(localBoomXLocations(:,2),self.NodeLocations(1:end-1,2),localBoomZLocations(:,2), 'k')
plot3(localBoomXLocations(:,3),self.NodeLocations(1:end-1,2),localBoomZLocations(:,3), 'k')
plot3(localBoomXLocations(:,4),self.NodeLocations(1:end-1,2),localBoomZLocations(:,4), 'k')


% plot sections
for x = 1:size(booms,1)
    plot3([localBoomXLocations(x,:), localBoomXLocations(x,1)],...
        ones(1,5) * self.NodeLocations(x,2), ...
        [localBoomZLocations(x,:), localBoomZLocations(x,1)], 'k')
end


daspect([1 1 1])
set(gca,'xtick',[])
set(gca,'ytick',[])
set(gca,'ztick',[])
axis off

%11.976026643803404,6.31867711130025 view angle
% 22.36073956101956,-88.34810784569146,11.226798206004561 camera pos


%% load
% in estimate surface
    for idx = 1:length(structure.FemModels)
        fig = figure;
        ax = axes('Parent',fig);
        structure.FemModels(idx).plot('Axis',ax,'PlotType','model');
        xlabel(ax, 'x');
        ylabel(ax, 'y');
        zlabel(ax ,'z');
        ax.View = [-120 30];
        axis(ax, 'equal');
    end
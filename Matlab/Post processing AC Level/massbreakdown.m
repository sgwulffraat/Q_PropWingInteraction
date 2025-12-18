clear all
close all

M = 'Propeller size phi02';
lgd = true;
aero = true;

%load results
if aero
    AeroRes = readtable(sprintf('../../Data/Initiator Aero Results/%s/collectedOutputs.xlsx', M));
else
AeroRes = readtable(sprintf('../../Data/Initiator NonAero Results/%s/collectedOutputs.xlsx', M));
end

map= gray(height(AeroRes));
colormap(gray);

data = [];
for i=1:height(AeroRes)
    mass = [];
    mass.ps_nelec = AeroRes.NonElectricPropulsionSystemMass(i);
    mass.ps_elec = AeroRes.ElectricPropulsionSystemMass(i);
    %mass_ps = AeroRes.PropulsionSystemMass(i);
    mass.payload = AeroRes.Harmonic_PLM(i);
    mass.wing = AeroRes.WingMass(i);
    mass.fuel = AeroRes.Harmonic_FM(i);
    MTOM = AeroRes.MTOM(i)*10^3;
    
    m = struct2cell(mass);
    mass.other = MTOM - sum([m{:}]);
    mass.mtom = MTOM;
    data = [data ;mass.payload mass.ps_nelec mass.ps_elec mass.wing mass.fuel mass.other];
    
end

%X = categorical({'Ref.','\phi=0.1','\phi=0.2','\phi=0.3'});
X = [1,3,5,7, 9, 11, 13, 15, 17];
figure('Name','massbreakdown')
b = bar(X,data/1000,'stacked', 'facecolor','flat', 'BarWidth', 0.55);
if lgd
    leg = legend('Payload', 'PS non elec', 'PS elec', 'Wing', 'Fuel', 'Other');
    leg.Position = [   0.1524,0.840047619047619,0.5196,0.0869];
    leg.NumColumns = 3;
end
ylabel('MTOM [tons]')

for k=1:size(data,2)
            b(k).CData=k;
end
cp = [copper; gray];
colormap(cp);
hBar = b;
D = data/1000;
mtoms = sum(D,2);
percs = (D./mtoms*100);

% text
xt = get(gca, 'XTick');
%set(groot, 'DefaultAxesTickLabelInterpreter', 'latex')
%set(groot, 'DefaultTextInterpreter', 'latex')
set(gca,'TickLabelInterpreter','Latex');
set(gca, 'XTick', xt, 'XTickLabel', {'Ref' '$\varphi$=0.1' '$\varphi$=0.2' '$\varphi$=0.3'})
yd = get(hBar, 'YData');
barbase = cumsum([zeros(size(D,1),1) D(:,1:end-1)],2);
for i = 1:size(D,1)
    for j =1:size(D,2)
        y = yd{j}(i)/2 + barbase(i,j);
        x = xt(i)+0.95;
        if percs(i,j) ~= 0
            text(x, y, sprintf('%.1f%%',percs(i,j)), 'HorizontalAlignment','center')
        end
    end
     x = xt(i);
     y = mtoms(i)+2;
     text(x, y, sprintf('%.2f',mtoms(i)), 'HorizontalAlignment','center')
end
daspect([2 20 1])
xlim([0 8.5]) %xlim([0 17])
ylim([0 70])




%% Save

folder = sprintf('figures/InitiatorAnalyses/%s/', M);

if ~exist(folder)
    mkdir(folder);
end

if aero
    add = 'aero';
else
    add = 'nonaero';
end

% get list of all figures
base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name, add,'.fig'])); 
    % PNG file
    %saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    %saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');
    
    % PNG
    print(handle, '-dpng', sprintf('%s/%s%s.png',folder,handle.Name, add), '-r300')
    % EPS
    print(handle, '-depsc', sprintf('%s/%s%s.eps',folder,handle.Name,add), '-r300')

end

% hB = b;
% hAx=gca;            % get a variable for the current axes handle
% hT=[];              % placeholder for text object handles
% for i=1:length(hB)  % iterate over number of bar objects
%     for j = 1:4
%         YData = hB(i).YData(j);
%         XData = hB(i).XData(j);
% 
%         text(i,YData,'test','vert','bottom','horiz','center');
%     end
%     %hT=[hT text(hB(i).XData+hB(i).XOffset,hB(i).YData,num2str(hB(i).YData.','%.3f'), ...
%      %                     'VerticalAlignment','bottom','horizontalalign','center')];
% end

%hAx.XTickLabel=X; % label the ticks




    
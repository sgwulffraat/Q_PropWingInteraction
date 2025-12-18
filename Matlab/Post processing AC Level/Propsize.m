clear all
close all

dir = 'Propeller size phi01'; %'Propeller size phi02';


%load results
AeroRes = readtable(sprintf('../../Data/Initiator Aero Results/%s/collectedOutputs.xlsx', dir));
 d = containers.Map;
 db = [0.1, 0.125, 0.15, 0.175, 0.2, 0.225, 0.25, 0.275, 0.3];

 figure('Name', 'MTOMvsDb')
 hold on
for i=1:height(AeroRes)
    MTOM = AeroRes.MTOM(i);
    name = AeroRes.aircraft(i);
    
    
    scatter(db(i),MTOM, 'k');
    
end

xlabel('Spanfraction covered by WTMP [-]')
ylabel('MTOM [tons]')
grid()
set(gcf,'Position',[231.6666666666667,205.6666666666667,560,284.6666666666666]);




folder = sprintf('figures/InitiatorAnalyses/%s', dir);


if ~exist(folder)
    mkdir(folder);
end

base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
    % PNG file
    %saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    %saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');
    
    % PNG
    print(handle, '-dpng', sprintf('%s/%s.png',folder,handle.Name), '-r300')
    % EPS
    print(handle, '-depsc', sprintf('%s/%s.eps',folder,handle.Name), '-r300')

end
clear all 
close all

data = readtable('../../Data/Initiator Aero Results/All Outputs.xlsx');

dCL_sur = data.cr_dCL/0.01;
dCD_sur = data.cr_dCDi/0.0001;

dCL_AP = data.dCL_AP/0.01;
dCD_AP = data.dCD_AP/0.0001;

figure('Name','dCL')
hold on
scatter(dCL_AP(10:13,:), dCL_sur(10:13,:), 'k', 'o')
scatter(dCL_AP(14:17,:), dCL_sur(14:17,:), 'k', 'x')
scatter(dCL_AP(1:9,:), dCL_sur(1:9,:), 'k', '*')
axis('equal')
xlabel('dCL - AP model [counts]')
ylabel('dCL - surrogate model [counts]')
grid
legend({'Case I', 'Case II', 'Case III'}, 'Location', 'North')


figure('Name','dCD')
hold on
scatter(dCD_AP(10:13,:), dCD_sur(10:13,:), 'k', 'o')
scatter(dCD_AP(14:17,:), dCD_sur(14:17,:), 'k', 'x')
scatter(dCD_AP(1:9,:), dCD_sur(1:9,:), 'k', '*')
axis('equal')
xlabel('dCD - AP model [counts]')
ylabel('dCD - surrogate model [counts]')
grid
legend({'Case I', 'Case II', 'Case III'}, 'Location', 'North')


%% save figures
folder = 'figures/InitiatorAnalyses/Surrogate/';

if ~exist(folder)
    mkdir(folder);
end

% get list of all figures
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

 
 
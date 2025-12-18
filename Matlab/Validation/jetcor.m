clear all
file = 'jetcorcomp.dat';


data = readtable(sprintf('Data/%s',file));
b = 10;

figure('Name', 'JetCorCom')
hold on
plot(data.y/10, data.cl_njet, 'k')
plot(data.y/10, data.cl_ncor, ':k')
plot(data.y/10, data.cl_1, '-.k')
plot(data.y/10, data.cl_2, '--k')
xlabel('y/b [-]')
ylabel('c_l [-]')

legend('No jet', 'No correction', 'Correction 1', 'Correction 2', 'Location', 'South')
set(gcf, 'Position', [712,532,560,289])

%% save
folder ='figures';
% get list of all figures
base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
    % PNG file
    saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');

end

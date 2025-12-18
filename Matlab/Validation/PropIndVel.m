clear all
close all


file = 'Data/propindvel.dat';
T =readtable(file);

ib_loc = 4.297;
wt_loc = 17.126;
ib_r = 2.144;
wt_r = 0.8167; 

figure('Name', 'PropIndVx')
grid()
hold on
plot(T.y, T.V1x_ib + T.V2x_ib, 'k')
plot(T.y, T.V1x_wt + T.V2x_wt, '--k')
%plot(T.y, T.V1x_wt + T.V2x_wt+T.V1x_ib + T.V2x_ib)
xline(ib_loc -ib_r, '-.');
xline(ib_loc +ib_r, '-.');
xline(wt_loc -wt_r, '-.');
xline(-wt_loc+wt_r, '-.');
xline(-ib_loc +ib_r, '-.');
xline(-ib_loc -ib_r, '-.');
set(gca,'xtick',[])
set(gca,'ytick',[])
xlabel('Spanwise position')
ylabel('Axial induced velocity')
set(gcf, 'Position', [60,60,560,325])

% -------------------------------
figure('Name', 'PropIndVz')
grid()
hold on
plot(T.y, T.V1z_ib + T.V2z_ib, 'k')
plot(T.y, T.V1z_wt + T.V2z_wt, '--k')

xline(ib_loc -ib_r, '-.');
xline(ib_loc +ib_r, '-.');
xline(wt_loc -wt_r, '-.');
xline(-wt_loc+wt_r, '-.');
xline(-ib_loc +ib_r, '-.');
xline(-ib_loc -ib_r, '-.');
set(gca,'xtick',[])
set(gca,'ytick',[])
xlabel('Spanwise position')
ylabel('Tangential induced velocity')
set(gcf, 'Position', [60,60,560,325])
legend('Main propeller', 'WTM propeller', 'Position', [0.201952259881156,0.794554650569213,0.232738095238095,0.108987603305785])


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


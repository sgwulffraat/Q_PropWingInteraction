clear all
close all
bss = {"TP_tip_high_01_kink0_ATRairfoil","TP_tip_high_02_kink0_ATRairfoil", "TP_tip_high_03_kink0_ATRairfoil"};
markers = {'o', '+', '*'};
%-------- compare avl to clean normalised as validation---------------
figure('Name', 'AVLvsCleanValdiff')
grid()
hold on
for i = 1:length(bss)
    bs = bss{i};
    file = sprintf('../../Data/Results/%s/Results.dat', bs);
    T =readtable(file);
    mkr = markers{i};
    or = T(T.Sweep=="original",:);
    dclean =  (T.Wingmass_clean -T.Wingmass_avl)./ T.Wingmass_avl;
    fracavl = T.Wingmass_avl/or.Wingmass_avl;
    fraccl = T.Wingmass_clean/or.Wingmass_clean;
    scatter(fracavl, dclean*100, mkr, 'k')
end

xlabel('Normalised wingmass - AVL [-]')
ylabel({'Difference in wingmass' ; 'AVL vs. VLM [%]'})
set(gcf, 'Position', [566.3,226.3,560,323.3])
 
%% 
figure('Name', 'AVLvsCleanVal')
grid()
hold on
for i = 1:length(bss)
    bs = bss{i};
    file = sprintf('../../Data/Results/%s/Results.dat', bs);
    T =readtable(file);
    mkr = markers{i};
    or = T(T.Sweep=="original",:);
    dclean =  (T.Wingmass_clean -T.Wingmass_avl)./ T.Wingmass_avl;
    fracavl = T.Wingmass_avl/or.Wingmass_avl;
    fraccl = T.Wingmass_clean/or.Wingmass_clean;
    scatter(fracavl, fraccl, mkr, 'k')
end

xlabel('Normalised wingmass - AVL [-]')
ylabel('Normised wingmass - VLM [-] ')
set(gcf, 'Position', [566.3,226.3,560,323.3])
leg = legend('$\varphi$=0.1','$\varphi$=0.2', '$\varphi$=0.3','Location', 'SouthEast', 'Interpreter', 'latex');
leg.Title.String = 'Reference design';
 %% save figures
folder = sprintf('figures');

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
    saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');

end

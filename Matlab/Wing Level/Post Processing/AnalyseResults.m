clear all
close all
baseline = "TP_tip_high_01_kink0_ATRairfoil";
file = sprintf('../../../Data/Results/%s/Results.dat', baseline);
T =readtable(file);
 
ymax = max(T.Wingmass_Aero);
ymin = min(T.Wingmass_Aero);
 %Sweeps = unique(T.Sweep);  % variables swept
 Sweeps = {'A', 'original', 'phi', 'phi_A', 'yb'};
 markers = {'o', '+', '*', 'x', 's', 'd'};
 d = containers.Map;
 d('yb') = 4;
 d('A') = 3;
 d('phi') = 2;
 d('phi_A') = 2;
 
 %% Wing weight without propulsion system mass and cable weight
 
 % -------- Compare full aero to clean -----------
 figure('Name', 'FullvsClean')
 grid()
 hold on
 for i=1:length(Sweeps)
     var = string(Sweeps{i});
     results = T(T.Sweep==var,:);
     res_or = T(T.Sweep=="original",:);
     mkr = markers{i};
     if var~='original'
         j = d(var);
         var_min = min(results{:,j});
         var_max = max(results{:,j});
         results_ = sortrows(results, j);

         nbgray = sum(results_{:,j}>res_or{1,j});
         graymap= gray(nbgray+3);
         %[ones(height(results_),1),G',G'];
         gc = (graymap);
         gc = gc(3:end-1,:);
         
         copmap = copper(height(results_) - nbgray+1);
         cc = flipud(copmap);
         cc = cc(1:end-1,:);
         c = [cc; gc];
         colormap(c);
     else
         results_ = results;
         map = [0 0 0];
         c = colormap(map);
     end
     
     scatter(results_.Wingmass_Aero, results_.Wingmass_clean,[], c, mkr)
     hold on
 end
 colormap([ flipud(copper(100)); (gray(100))])
 colorbar
 colorbar('Ticks',[0,0.5,1],...
         'TickLabels',{'Low','Reference','High'})
 legd = Sweeps;
 legd{1} = '$A_R$';
 legd{2} = 'Original';
 legd{3} = '$\varphi$';
 legd{4} = '$\varphi - A_R$';
 legd{5} = '$\eta$';
 legend(legd, 'Location', 'southeast', 'Interpreter', 'latex')
 xlabel('Wingmass - full aerodynamic interaction model [kg] ')
 ylabel('Wingmass - clean wing aerodynamic model [kg] ')
 axis equal
 %ylim([5180, 5320])
% (T.Sweep =='phi')

%%
%-------- compare avl to clean ---------------
figure('Name', 'AVLvsClean')
grid()
hold on
 for i=1:length(Sweeps)
     var = string(Sweeps{i});
     results = T(T.Sweep==var,:);
     mkr = markers{i};
     if var~='original'
         j = d(var);
         var_min = min(results{:,j});
         var_max = max(results{:,j});
         results_ = sortrows(results, j);

         map= gray(height(results_)+1);
         %[ones(height(results_),1),G',G'];
         c = colormap(flipud(map));
         c = c(2:end,:);
     else
         results_ = results;
         map = [0 0 0];
         c = colormap(map);
     end
     
     scatter(results_.Wingmass_avl, results_.Wingmass_clean,[], c, mkr)
     hold on
 end
 
 legend(legd, 'Location', 'southeast')
 xlabel('Wingmass - avl [kg] ')
 ylabel('Wingmass - clean wing aerodynamic model [kg] ')
 axis equal
 %ylim([5180, 5320])
 
 
%------ compare coupled and uncoupled disk area with phi -------
figure('Name', 'CoupledAvsUncoupled')
grid()
hold on
i =0;
 for var={'phi', 'phi_A'}
    i = i+1;
     results_ = T(T.Sweep==string(var),:);
     mkr = markers{i};
     
     scatter(results_.phi, results_.Wingmass_Aero, mkr, 'k')
 end
 
 %legend(legd)
 xlabel('phi[-] ')
 ylabel('Wingmass - Aero [kg] ')
 legend('constant disk area', 'coupled diks area')
 %ylim([5180, 5320])
 
 


%% for each sweep compare clean and full
e = containers.Map;
e('yb') = 'Spanwise location [-]';
e('phi') = 'Shaft power ratio [-]';
e('A') = 'Area ratio [-]';
e('phi_A') = 'Shaft power ratio (coupled to area ratio) [-]';
 for i=1:length(Sweeps)
     var = string(Sweeps{i});
     res_or = T(T.Sweep=="original",:);
     if var ~= "original"
         figure('Name', sprintf('Sweep%s',var))
         hold on
         grid()
         results_ = T(T.Sweep==var,:);
         idx = d(var);
         lab = e(var);
         a1 = scatter(table2array(results_(:,idx)), results_.Wingmass_Aero,'o', 'k');
         hold on
         scatter(table2array(res_or(:,idx)), res_or.Wingmass_Aero,'o', 'k')
      
         a2= scatter(table2array(results_(:,idx)), results_.Wingmass_clean,'x', 'k');
         scatter(table2array(res_or(:,idx)), res_or.Wingmass_clean,'x', 'k')
         legend([a1;a2],{'Full-aerodynamic', 'Clean-aerodynamic'})
         ylim([ymin, ymax])
         ylabel('Wingmass [kg] ')
         xlabel(lab)
     end
 end
 
 
 
 %% Propulsion system mass and cable weight
 
 % propulsion sysmtem mass swept over shaft power ratio
 var = "phi";
 results = T(T.Sweep==var,:);
 figure('Name', 'PropulsionSystemMassvsPhi')
 hold on
 grid()
 scatter(results.phi, results.PropulsionSystemMass, 'o', 'k'); 
 scatter(res_or.phi, res_or.PropulsionSystemMass, 'o', 'k');
 xlabel('Shaft power ratio [-]');
 ylabel('Propulsion System Mass [kg]');
  set(gcf,'Position',[231.6666666666667,205.6666666666667,560,284.6666666666666]);
 
 % propulsion sysmtem mass swept over shaft power ratio
 var = "phi";
 results = T(T.Sweep==var,:);
 figure('Name', 'WingPropulsionSystemMassvsPhi')
 hold on
 grid()
 scatter(results.phi, results.PropulsionSystemMass+results.Wingmass_Aero, 'o', 'k'); 
 scatter(res_or.phi, res_or.PropulsionSystemMass+res_or.Wingmass_Aero, 'o', 'k');
 
 scatter(results.phi, results.PropulsionSystemMass+results.Wingmass_clean, 'x', 'k'); 
 scatter(res_or.phi, res_or.PropulsionSystemMass+res_or.Wingmass_clean, 'x', 'k');
 xlabel('Shaft power ratio [-]');
 ylabel('Wing & Propulsion System Mass [kg]');
 set(gcf,'Position',[231.6666666666667,205.6666666666667,560,284.6666666666666]);
%  
%  % propulsion sysmtem mass swep over shaft power ratio
% figure('Name', 'CableMassvsPhi')
% hold on
% grid()
% scatter(results.phi, results.CableMass, 'o', 'k');
% scatter(res_or.phi, res_or.CableMass, 'o', 'k');
% xlabel('Shaft power ratio [-]');
% ylabel('Cable Mass [kg]');


%% A sweep for phi = 0.3, and phi = 0.2

     results = T(T.Sweep=="Aphi03",:);
     figure('Name', 'Aphi03')
     hold on
     grid()
     idx = d(var);
     lab = e(var);
     a1 =scatter(results.Area_ratio, results.Wingmass_Aero,'o', 'k');
     hold on
     a2 =scatter(results.Area_ratio, results.Wingmass_clean,'x', 'k');
     legend([a1;a2],{'Full-aerodynamic', 'Clean-aerodynamic'}, 'Location', 'southwest')
  %   ylim([5170, 5320])
     xlim([0.76, 0.9])
     ylabel('Wingmass [kg] ')
     xlabel('Area ratio [-]')
     
     
     resA = T(T.Sweep=="A",:);
     resO = T(T.Sweep=="original",:);
     results = [resA; resO];
     figure('Name', 'Aphi02')
     hold on
     grid()
     idx = d(var);
     lab = e(var);
     a1 =scatter(results.Area_ratio, results.Wingmass_Aero,'o', 'k');
     hold on
     a2 =scatter(results.Area_ratio, results.Wingmass_clean,'x', 'k');
     legend([a1;a2],{'Full-aerodynamic', 'Clean-aerodynamic'}, 'Location', 'southwest')
   %  ylim([5170, 5320])
     xlim([0.76, 0.9])
     ylabel('Wingmass [kg] ')
     xlabel('Area ratio [-]')
 
     
   
     
     

%% save figures
folder = sprintf('figures/%s/', baseline);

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

 
 
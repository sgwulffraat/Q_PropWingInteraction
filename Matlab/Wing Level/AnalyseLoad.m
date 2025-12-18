clear

 T =readtable('../Data/Results/Results.dat');
 
 Sweeps = unique(T.Sweep);  % variables swept
 d = containers.Map;
 d('yb') = 4;
 d('A') = 3;
 d('phi') = 2;
 d('phi_A') = 2;
 
 for i=1:length(Sweeps)
     var = string(Sweeps{i});
     results = T(T.Sweep==var,:);
     if var~='original'
         figure()
         j = d(var);
         var_min = min(results{:,j});
         var_max = max(results{:,j});
         results_ = sortrows(results, j);
        
         for k=1:height(results_)
             strip_idx = results_.Strip_data_idx(k);
             strip_data_name = sprintf('../Data/Results/Strip_idx_%i.dat',strip_idx);
             P = readtable(strip_data_name);
             plot(P.y, P.cl)
             hold on
         end

         map= gray(height(results_)+1);
         %[ones(height(results_),1),G',G'];
         c = colormap(flipud(map));
         c = c(2:end,:);

       % plot(results_.Wingmass_Aero, results_.Wingmass_clean,[], c, mkr)
        hold on
     end
 end